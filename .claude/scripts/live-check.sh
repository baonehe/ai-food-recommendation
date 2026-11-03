#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage:
  live-check.sh run <project-dir> <task> <feature> <success|failure> <evidence-dir> --expect <code|nonzero> -- <command...>
  live-check.sh record <project-dir> <task> <feature> <success|failure> <pass|fail> <evidence-file> [-- <what was done>]
  live-check.sh check <project-dir> <task>
  live-check.sh render <project-dir> <task>

run     runs the command from the project root, writes its output to
        <evidence-dir>/<feature>-<case>-<n>.log, and appends a row to
        knowledge-base/tasks/<task>/live-check.tsv. The row is pass when the
        exit code matches --expect. It exits 0 once the row is written.
record  appends a row for a drive with no single command, such as a browser drive.
check   prints one line per problem in the record of every feature plan.md
        lists. Exits 1 on a problem, 3 when diff-scope.sh exits 3, else 0.
render  writes the newest row of each feature and case into test-report.md,
        between <!-- live:begin --> and <!-- live:end -->.
EOF
}

bad() {
	usage >&2
	exit 2
}

fail2() {
	echo "✗ live-check.sh: $1" >&2
	exit 2
}

[ $# -ge 1 ] || bad
case "$1" in
-h|--help) usage; exit 0 ;;
esac

SUB=$1
shift

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PARSE="$SCRIPTS/doc-parse.awk"
TAB=$(printf '\t')

valid_word() {
	case "$1" in
	''|*[!A-Za-z0-9._-]*) return 1 ;;
	esac
	return 0
}

valid_task() {
	case "$1" in
	''|*/*|*..*) return 1 ;;
	esac
	return 0
}

valid_case() {
	case "$1" in
	success|failure) return 0 ;;
	esac
	return 1
}

open_task() {
	[ -d "$1" ] || fail2 "no such project directory: $1"
	valid_task "$2" || fail2 "task name must not be empty or contain '/' or '..': $2"
	PROJECT=$(CDPATH= cd -- "$1" && pwd -P)
	TASK=$2
	TDIR="$PROJECT/knowledge-base/tasks/$TASK"
	[ -d "$TDIR" ] || fail2 "no task folder: knowledge-base/tasks/$TASK"
	TSV="$TDIR/live-check.tsv"
}

need_hasher() {
	if command -v sha256sum >/dev/null 2>&1; then
		HASHER="sha256sum"
	elif command -v shasum >/dev/null 2>&1; then
		HASHER="shasum -a 256"
	else
		echo "✗ live-check.sh needs sha256sum or shasum, and found neither" >&2
		exit 1
	fi
}

hash_file() {
	$HASHER "$1" | cut -d ' ' -f 1
}

inside_project() {
	case "$1" in
	"$PROJECT"/?*) return 0 ;;
	esac
	return 1
}

abs_dir() {
	case "$1" in
	/*) _ad=$1 ;;
	*) _ad=$PROJECT/$1 ;;
	esac
	mkdir -p "$_ad"
	CDPATH= cd -- "$_ad" && pwd -P
}

skill_name() {
	_sk=-
	for _d in "$PROJECT"/.claude/skills/verify-*; do
		[ -d "$_d" ] && { _sk=$(basename "$_d"); break; }
	done
	printf '%s' "$_sk"
}

head_commit() {
	git -C "$PROJECT" rev-parse HEAD 2>/dev/null || {
		echo "✗ live-check.sh needs a git repository with a commit: $PROJECT" >&2
		exit 1
	}
}

next_second() {
	_s=$(date +%s)
	while [ "$(date +%s)" = "$_s" ]; do
		sleep 0.1 2>/dev/null || sleep 1
	done
}

append_row() {
	_commit=$1
	_state=$2
	_feature=$3
	_case=$4
	_outcome=$5
	_exit=$6
	_expect=$7
	_evidence=$8
	_sha=$9
	shift 9
	_cmd=$(printf '%s' "$1" | tr '\t\n' '  ')
	if [ ! -f "$TSV" ]; then
		printf 'time\tcommit\tstate\tfeature\tcase\toutcome\texit\texpect\tevidence\tsha256\tenvironment\tcommand\n' > "$TSV"
	fi
	next_second
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s %s\t%s\n' \
		"$(date '+%Y%m%d%H%M.%S')" "$_commit" "$_state" "$_feature" "$_case" \
		"$_outcome" "$_exit" "$_expect" "$_evidence" "$_sha" \
		"$(uname -s)" "$(skill_name)" "$_cmd" >> "$TSV"
}

repo_state() {
	if [ -n "$(git -C "$PROJECT" status --porcelain 2>/dev/null)" ]; then
		printf 'dirty'
	else
		printf 'clean'
	fi
}

sub_run() {
	[ $# -ge 9 ] || bad
	[ "$6" = "--expect" ] || bad
	[ "$8" = "--" ] || bad
	open_task "$1" "$2"
	feature=$3
	cs=$4
	edir=$5
	expect=$7
	valid_word "$feature" || fail2 "feature name may hold letters, digits, '.', '_' and '-' only: $feature"
	valid_case "$cs" || fail2 "case must be success or failure: $cs"
	case "$expect" in
	nonzero) ;;
	''|*[!0-9]*) fail2 "--expect takes an exit code or nonzero: $expect" ;;
	esac
	shift 8
	[ $# -ge 1 ] || bad
	need_hasher
	commit=$(head_commit)
	state=$(repo_state)
	abs=$(abs_dir "$edir")
	inside_project "$abs" || fail2 "the evidence directory must sit inside the project: $edir"
	n=1
	while [ -e "$abs/$feature-$cs-$n.log" ]; do n=$((n + 1)); done
	log="$abs/$feature-$cs-$n.log"
	rc=0
	(cd "$PROJECT" && "$@") > "$log" 2>&1 || rc=$?
	outcome=fail
	if [ "$expect" = nonzero ]; then
		[ "$rc" -ne 0 ] && outcome=pass
	else
		[ "$rc" -eq "$expect" ] && outcome=pass
	fi
	append_row "$commit" "$state" "$feature" "$cs" "$outcome" "$rc" "$expect" \
		"${log#"$PROJECT"/}" "$(hash_file "$log")" "$*"
}

sub_record() {
	[ $# -ge 6 ] || bad
	open_task "$1" "$2"
	feature=$3
	cs=$4
	outcome=$5
	file=$6
	valid_word "$feature" || fail2 "feature name may hold letters, digits, '.', '_' and '-' only: $feature"
	valid_case "$cs" || fail2 "case must be success or failure: $cs"
	case "$outcome" in
	pass|fail) ;;
	*) fail2 "outcome must be pass or fail: $outcome" ;;
	esac
	shift 6
	what=-
	if [ $# -gt 0 ]; then
		[ "$1" = "--" ] || bad
		shift
		[ $# -eq 0 ] || what="$*"
	fi
	case "$file" in
	/*) ;;
	*) [ -f "$file" ] || file="$PROJECT/$file" ;;
	esac
	[ -f "$file" ] || fail2 "no such evidence file: $file"
	fdir=$(CDPATH= cd -- "$(dirname -- "$file")" && pwd -P)
	abs="$fdir/$(basename -- "$file")"
	inside_project "$abs" || fail2 "the evidence file must sit inside the project: $file"
	need_hasher
	commit=$(head_commit)
	state=$(repo_state)
	append_row "$commit" "$state" "$feature" "$cs" "$outcome" "-" "-" \
		"${abs#"$PROJECT"/}" "$(hash_file "$abs")" "$what"
}

newest_row() {
	[ -f "$TSV" ] || return 0
	awk -F '\t' -v f="$1" -v c="$2" 'NR > 1 && $4 == f && $5 == c { r = $0 } END { if (r != "") print r }' "$TSV"
}

sub_check() {
	[ $# -eq 2 ] || bad
	open_task "$1" "$2"
	need_hasher
	PLAN="$TDIR/plan.md"
	[ -f "$PLAN" ] || return 0
	listed=$(awk -v part=section -v name="Features to verify" -f "$PARSE" "$PLAN" |
		sed -n 's/^[-*][[:space:]]*`\([A-Za-z0-9._-][A-Za-z0-9._-]*\)`.*/\1/p')
	[ -n "$listed" ] || return 0

	TMPD=$(mktemp -d)
	trap 'rm -rf "$TMPD"' EXIT
	scope_rc=0
	sh "$SCRIPTS/diff-scope.sh" "$PROJECT" "$TASK" > "$TMPD/scope" 2> "$TMPD/scope.err" || scope_rc=$?
	case $scope_rc in
	0|3) ;;
	*)
		cat "$TMPD/scope.err" >&2
		exit "$scope_rc"
		;;
	esac
	if [ -f "$TSV" ]; then
		awk -F '\t' 'NR > 1 { print $9 }' "$TSV" > "$TMPD/evidence"
	else
		: > "$TMPD/evidence"
	fi
	grep -vxFf "$TMPD/evidence" "$TMPD/scope" > "$TMPD/paths" || true

	problems=0
	problem() {
		problems=1
		printf '%s\n' "$1"
	}

	for f in $listed; do
		for cs in success failure; do
			row=$(newest_row "$f" "$cs")
			if [ -z "$row" ]; then
				problem "$f: no $cs row in live-check.tsv"
				continue
			fi
			IFS=$TAB read -r time commit state _f _c outcome code expect ev sha env cmd <<EOF
$row
EOF
			if [ "$outcome" != pass ]; then
				problem "$f: the newest $cs row is $outcome"
				continue
			fi
			if [ ! -f "$PROJECT/$ev" ]; then
				problem "$f: the evidence file of the $cs row is missing: $ev"
			elif [ "$(hash_file "$PROJECT/$ev")" != "$sha" ]; then
				problem "$f: the evidence file of the $cs row changed after the drive: $ev"
			fi
			git -C "$PROJECT" merge-base --is-ancestor "$commit" HEAD >/dev/null 2>&1 ||
				problem "$f: the $cs row's commit $(printf '%s' "$commit" | cut -c1-7) is not an ancestor of HEAD"
			stamp="$TMPD/stamp"
			if touch -t "$time" "$stamp" 2>/dev/null; then
				newer=$(cd "$PROJECT" && while IFS= read -r p; do
					[ -n "$p" ] || continue
					at=$p
					while [ ! -e "$at" ] && [ "$at" != . ]; do at=$(dirname -- "$at"); done
					[ -n "$(find "./$at" -prune -newer "$stamp")" ] && printf '%s\n' "$p"
				done < "$TMPD/paths" || true)
				for p in $newer; do
					problem "$f: changed after the $cs drive: $p"
				done
			else
				problem "$f: the $cs row has an unreadable time: $time"
			fi
		done
	done

	[ "$problems" -eq 0 ] || exit 1
	[ "$scope_rc" -eq 0 ] || exit 3
	exit 0
}

sub_render() {
	[ $# -eq 2 ] || bad
	open_task "$1" "$2"
	REPORT="$TDIR/test-report.md"
	[ -f "$REPORT" ] || fail2 "no test-report.md in knowledge-base/tasks/$TASK"
	[ "$(grep -c '^<!-- live:begin -->$' "$REPORT")" -eq 1 ] &&
		[ "$(grep -c '^<!-- live:end -->$' "$REPORT")" -eq 1 ] || {
		echo "✗ live-check.sh: test-report.md needs one <!-- live:begin --> line and one <!-- live:end --> line" >&2
		exit 1
	}
	TMPD=$(mktemp -d)
	trap 'rm -rf "$TMPD"' EXIT
	: > "$TMPD/bullets"
	if [ -f "$TSV" ]; then
		awk -F '\t' '
			NR == 1 { next }
			{
				key = $4 SUBSEP $5
				if (!(key in row)) order[++n] = key
				row[key] = $0
			}
			END {
				for (i = 1; i <= n; i++) {
					split(row[order[i]], c, "\t")
					printf "- `%s` %s: %s, exit %s against %s, evidence `%s`, commit `%s`\n", c[4], c[5], c[6], c[7], c[8], c[9], substr(c[2], 1, 7)
				}
			}
		' "$TSV" > "$TMPD/bullets"
	fi
	awk -v bullets="$TMPD/bullets" '
		$0 == "<!-- live:begin -->" {
			print
			while ((getline l < bullets) > 0) print l
			close(bullets)
			skip = 1
			next
		}
		$0 == "<!-- live:end -->" { skip = 0 }
		!skip { print }
	' "$REPORT" > "$TMPD/report"
	cat "$TMPD/report" > "$REPORT"
}

case "$SUB" in
run) sub_run "$@" ;;
record) sub_record "$@" ;;
check) sub_check "$@" ;;
render) sub_render "$@" ;;
*) bad ;;
esac
