#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
  batch-store.sh new <project-dir> <batch-id>     create a batch, print its dir
  batch-store.sh dir <project-dir> <batch-id>     print an existing batch's dir
  batch-store.sh list <project-dir>               batch ids, oldest first
  batch-store.sh get <batch-dir> <record> <key>   one value; <record> is batch or a task
  batch-store.sh set <batch-dir> <record> <key=value>...   authorized only once
  batch-store.sh revoke <batch-dir> <task>        drop one task from the authorization
  batch-store.sh add <batch-dir> <task>           claim a task, stage queued
  batch-store.sh tasks <batch-dir>                claimed tasks, one per line
  batch-store.sh block <batch-dir> <task> <reason>
  batch-store.sh resume <batch-dir> <task>        clear the block and the repair count
  batch-store.sh pause <batch-dir> <task>         block the task until resume
  batch-store.sh cancel <batch-dir> <task>        a final stage; keeps the worktree and the MR
  batch-store.sh lock <batch-dir> <pid>           take the supervisor lock for <pid>
  batch-store.sh unlock <batch-dir>
  batch-store.sh mark <worktree> <batch-dir> <task>
  batch-store.sh here <dir>                       "<batch-dir>\t<task>" for a batch worktree
  batch-store.sh ask <dir> <question> [<option>...]   record a question, its options, and the diff stat
  batch-store.sh print <worktree> <task>          fingerprint of the worktree's state
  batch-store.sh ran <batch-dir> <task> <action>  record an action the session finished
  batch-store.sh handover <batch-dir> <task>      hand the task's worktree back to the user
EOF
	exit 2
}

[ $# -ge 1 ] || usage
CMD=$1
shift

HOME_DIR=${BAOOS_HOME:-${HOME:-}/.baoos}

# The checksum keeps two checkouts that share a folder name apart.
repo_dir() {
	_rd_abs=$(CDPATH= cd -- "$1" && pwd)
	_rd_sum=$(printf '%s' "$_rd_abs" | cksum | cut -d' ' -f1)
	printf '%s/batches/%s-%s\n' "$HOME_DIR" "$(basename -- "$_rd_abs")" "$_rd_sum"
}

check_name() {
	case "$1" in
	'' | */* | *..* | .*) echo "✗ not a valid name: $1" >&2; exit 2 ;;
	esac
}

record_file() {
	if [ "$2" = batch ]; then
		printf '%s/batch\n' "$1"
	else
		check_name "$2"
		printf '%s/tasks/%s\n' "$1" "$2"
	fi
}

# A temporary file and a rename, so a reader never sees half a write.
write_record() {
	_wr_file=$1
	shift
	_wr_tmp="$(dirname -- "$_wr_file")/.$(basename -- "$_wr_file").tmp"
	_wr_new=$(mktemp)
	for _wr_pair in "$@"; do
		case "$_wr_pair" in
		*=*) ;;
		*) rm -f "$_wr_new"; echo "✗ not key=value: $_wr_pair" >&2; exit 2 ;;
		esac
		printf '%s\n' "$_wr_pair" | tr '\n\t' '  ' | sed 's/ $//' >> "$_wr_new"
		printf '\n' >> "$_wr_new"
	done
	{ [ -f "$_wr_file" ] && cat "$_wr_file"; true; } | awk -v newf="$_wr_new" '
		BEGIN {
			while ((getline line < newf) > 0) {
				k = line; sub(/=.*/, "", k)
				v = line; sub(/^[^=]*=/, "", v)
				if (!(k in val)) order[++n] = k
				val[k] = v
			}
		}
		{
			k = $0; sub(/=.*/, "", k)
			if (k in val) { if (!(k in done)) { print k "=" val[k]; done[k] = 1 } }
			else print
		}
		END { for (i = 1; i <= n; i++) if (!(order[i] in done)) print order[i] "=" val[order[i]] }
	' > "$_wr_tmp"
	rm -f "$_wr_new"
	mv "$_wr_tmp" "$_wr_file"
}

read_key() {
	[ -f "$1" ] || return 0
	sed -n "s/^$2=//p" "$1" | tail -n 1
}

git_dir() {
	git -C "$1" rev-parse --absolute-git-dir 2>/dev/null
}

# Each of these exists only because an earlier step failed.
is_repair() {
	case "$1" in
	/b-implement-debug | /b-implement-review-fix | fix-ci | fix-review) return 0 ;;
	*) return 1 ;;
	esac
}

fingerprint() {
	_fp_tasks="$1/knowledge-base/tasks/$2"
	{
		git -C "$1" rev-parse HEAD 2>/dev/null || true
		git -C "$1" status --porcelain 2>/dev/null || true
		git -C "$1" diff HEAD 2>/dev/null || true
		git -C "$1" ls-files -o --exclude-standard 2>/dev/null | while IFS= read -r _fp_f; do
			cat -- "$1/$_fp_f" 2>/dev/null || true
		done
		# The task folder may be ignored by git, and its files are the state
		# every gate reads, so it is hashed on its own.
		[ -d "$_fp_tasks" ] && find "$_fp_tasks" -type f | LC_ALL=C sort | while IFS= read -r _fp_f; do
			printf '%s\n' "$_fp_f"
			cat -- "$_fp_f"
		done
		true
	} | cksum | cut -d' ' -f1
}

case "$CMD" in
new)
	[ $# -eq 2 ] || usage
	check_name "$2"
	dir="$(repo_dir "$1")/$2"
	[ ! -e "$dir" ] || { echo "✗ batch already exists: $2" >&2; exit 1; }
	mkdir -p "$dir/tasks" "$dir/log"
	write_record "$dir/batch" "id=$2" "project=$(CDPATH= cd -- "$1" && pwd)"
	printf '%s\n' "$dir"
	;;
dir)
	[ $# -eq 2 ] || usage
	check_name "$2"
	dir="$(repo_dir "$1")/$2"
	[ -f "$dir/batch" ] || { echo "✗ no batch $2 for this checkout" >&2; exit 1; }
	printf '%s\n' "$dir"
	;;
list)
	[ $# -eq 1 ] || usage
	base=$(repo_dir "$1")
	[ -d "$base" ] || exit 0
	for d in "$base"/*/; do
		[ -f "$d/batch" ] && basename -- "$d"
	done | LC_ALL=C sort
	;;
get)
	[ $# -eq 3 ] || usage
	read_key "$(record_file "$1" "$2")" "$3"
	;;
set)
	[ $# -ge 3 ] || usage
	f=$(record_file "$1" "$2")
	[ "$2" = batch ] || [ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	# A recorded authorization changes only through revoke, so no session can
	# widen what the user approved at start, even after emptying it.
	if [ "$2" = batch ] && [ -f "$f" ] && grep -q '^authorized=' "$f"; then
		for pair in "$@"; do
			case "$pair" in
			authorized=*) echo "✗ the authorization is already recorded; narrow it with revoke, or start a new batch" >&2; exit 1 ;;
			esac
		done
	fi
	shift 2
	write_record "$f" "$@"
	;;
revoke)
	[ $# -eq 2 ] || usage
	f=$(record_file "$1" batch)
	case " $(read_key "$f" authorized) " in
	*" $2 "*) ;;
	*) echo "✗ the authorization does not name $2" >&2; exit 1 ;;
	esac
	write_record "$f" "authorized=$(read_key "$f" authorized | tr ' ' '\n' | grep -vxF -- "$2" | tr '\n' ' ' | sed 's/ *$//')"
	;;
add)
	[ $# -eq 2 ] || usage
	check_name "$2"
	mkdir -p "$1/tasks"
	# mkdir is atomic, so two supervisors claiming one task cannot both win.
	mkdir "$1/tasks/.claim-$2" 2>/dev/null || { echo "✗ task already claimed: $2" >&2; exit 1; }
	write_record "$1/tasks/$2" "task=$2" "stage=queued" "attempts=0"
	;;
tasks)
	[ $# -eq 1 ] || usage
	for f in "$1"/tasks/*; do
		[ -f "$f" ] && basename -- "$f"
	done | LC_ALL=C sort
	;;
block)
	[ $# -eq 3 ] || usage
	f=$(record_file "$1" "$2")
	[ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	write_record "$f" "blocked=$3"
	;;
resume)
	[ $# -eq 2 ] || usage
	f=$(record_file "$1" "$2")
	[ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	write_record "$f" "blocked=" "attempts=0" "last_action=" "last_print="
	;;
pause)
	[ $# -eq 2 ] || usage
	f=$(record_file "$1" "$2")
	[ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	write_record "$f" "blocked=paused by the user"
	;;
cancel)
	[ $# -eq 2 ] || usage
	f=$(record_file "$1" "$2")
	[ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	write_record "$f" "stage=cancelled"
	;;
lock)
	[ $# -eq 2 ] || usage
	if ! mkdir "$1/lock" 2>/dev/null; then
		holder=$(cat "$1/lock/pid" 2>/dev/null || true)
		if [ -n "$holder" ] && kill -0 "$holder" 2>/dev/null; then
			echo "✗ a supervisor already runs this batch (pid $holder)" >&2
			exit 1
		fi
		rm -rf "$1/lock"
		mkdir "$1/lock" 2>/dev/null || { echo "✗ lost the race for the lock" >&2; exit 1; }
	fi
	printf '%s\n' "$2" > "$1/lock/pid"
	;;
unlock)
	[ $# -eq 1 ] || usage
	rm -rf "$1/lock"
	;;
mark)
	[ $# -eq 3 ] || usage
	gd=$(git_dir "$1") || { echo "✗ not a git checkout: $1" >&2; exit 1; }
	# The worktree's own git dir is private to it and never tracked, so the
	# marker cannot leak into a commit or into the main checkout.
	printf '%s\t%s\n' "$2" "$3" > "$gd/baoos-batch"
	;;
here)
	[ $# -eq 1 ] || usage
	gd=$(git_dir "$1") || exit 1
	[ -f "$gd/baoos-batch" ] || exit 1
	cat "$gd/baoos-batch"
	;;
ask)
	[ $# -ge 2 ] || usage
	wt=$1
	question=$2
	shift 2
	gd=$(git_dir "$wt") || exit 1
	[ -f "$gd/baoos-batch" ] || exit 1
	IFS='	' read -r bdir task < "$gd/baoos-batch"
	f="$bdir/tasks/$task"
	[ -f "$f" ] || exit 1
	n=0
	for option in "$@"; do
		n=$((n + 1))
		write_record "$f" "option$n=$option"
	done
	base=$(read_key "$bdir/batch" base)
	stat=""
	[ -z "$base" ] || stat=$(git -C "$wt" diff --stat "$base" 2>/dev/null | sed 's/^ *//' | paste -sd ';' - | sed 's/;/; /g')
	# The block goes last, so the report never shows a question without its options.
	write_record "$f" "options=$n" "diffstat=${stat:-no change since the batch base}" "blocked=question: $question"
	printf 'Recorded for the batch report, not asked here: %s\n' "$question"
	;;
print)
	[ $# -eq 2 ] || usage
	fingerprint "$1" "$2"
	;;
ran)
	[ $# -eq 3 ] || usage
	f=$(record_file "$1" "$2")
	[ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	wt=$(read_key "$f" worktree)
	attempts=$(read_key "$f" attempts)
	is_repair "$3" && attempts=$((${attempts:-0} + 1))
	write_record "$f" "last_action=$3" "last_print=$(fingerprint "${wt:-.}" "$2")" "attempts=${attempts:-0}"
	;;
handover)
	[ $# -eq 2 ] || usage
	f=$(record_file "$1" "$2")
	[ -f "$f" ] || { echo "✗ task not in this batch: $2" >&2; exit 1; }
	wt=$(read_key "$f" worktree)
	if [ -n "$wt" ] && gd=$(git_dir "$wt"); then
		rm -f "$gd/baoos-batch"
	fi
	write_record "$f" "handed_over=$(date '+%F %T')"
	;;
*)
	usage
	;;
esac
