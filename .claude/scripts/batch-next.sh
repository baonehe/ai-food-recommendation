#!/bin/sh
# The supervisor and /b-run-task both ask this script, so they never disagree
# about a task. It changes nothing.
set -eu

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STORE="$SCRIPTS/batch-store.sh"
PROVIDER=${BAOOS_BATCH_PROVIDER:-$SCRIPTS/batch-provider.sh}

RECORD=0
if [ "${1:-}" = "--record" ]; then
	RECORD=1
	shift
	[ $# -eq 3 ] || { echo "usage: batch-next.sh --record <batch-dir> <task> <action>" >&2; exit 2; }
else
	[ $# -eq 2 ] || { echo "usage: batch-next.sh <batch-dir> <task>" >&2; exit 2; }
fi
BDIR=$1
TASK=$2
[ -f "$BDIR/tasks/$TASK" ] || { echo "✗ $TASK is not in this batch" >&2; exit 1; }

get() { sh "$STORE" get "$BDIR" "$1" "$2"; }
field() { printf '%s\n' "$1" | sed -n "s/^$2=//p" | head -n 1; }

WT=$(get "$TASK" worktree)
MR=$(get "$TASK" mr)

# The MR facts that decide a remote action. A change in any of them is new
# information, so a repeat of the same action is not a loop.
remote_sig() {
	[ -n "$MR" ] && [ -d "$WT" ] || { echo none; return 0; }
	_rs=$(sh "$PROVIDER" status "$WT" "$MR" 2>/dev/null) || { echo unreachable; return 0; }
	printf '%s\n' "$_rs" | grep -E '^(head|ci|failed|threads|review)=' | cksum | cut -d' ' -f1
}

if [ "$RECORD" = 1 ]; then
	sh "$STORE" ran "$BDIR" "$TASK" "$3"
	sh "$STORE" set "$BDIR" "$TASK" "last_remote=$(remote_sig)"
	[ "$3" = fix-review ] && [ -n "$MR" ] &&
		sh "$STORE" set "$BDIR" "$TASK" "addressed=$(sh "$PROVIDER" status "$WT" "$MR" 2>/dev/null | sed -n 's/^threads=//p')"
	exit 0
fi

say() {
	printf '%s\t%s\n' "$1" "$2"
	exit 0
}

is_repair() {
	case "$1" in
	/b-implement-debug | /b-implement-review-fix | fix-ci | fix-review) return 0 ;;
	*) return 1 ;;
	esac
}

work() {
	if is_repair "$1"; then
		_max=$(get batch max_repairs)
		_n=$(get "$TASK" attempts)
		if [ -n "$_max" ] && [ "${_n:-0}" -ge "$_max" ]; then
			say blocked "repair limit: $_n attempts used, the last on $1"
		fi
	fi
	if [ "$(get "$TASK" last_action)" = "$1" ] &&
		[ "$(get "$TASK" last_print)" = "$(sh "$STORE" print "$WT" "$TASK")" ]; then
		case "$1" in
		publish | fix-ci | fix-review)
			[ "$(get "$TASK" last_remote)" = "$(remote_sig)" ] &&
				say blocked "no progress: $1 ran and changed nothing"
			;;
		*) say blocked "no progress: $1 ran and changed nothing" ;;
		esac
	fi
	say "$1" "$2"
}

[ "$(get "$TASK" stage)" != cancelled ] || say cancelled "cancelled by the user"
blocked=$(get "$TASK" blocked)
[ -z "$blocked" ] || say blocked "$blocked"

req="$WT/knowledge-base/tasks/$TASK/requirement.md"
[ -f "$req" ] || req="$(get batch project)/knowledge-base/tasks/$TASK/requirement.md"
if [ -f "$req" ]; then
	deps=$(sed -n 's/^Blocked by:[[:space:]]*//p' "$req" | head -n 1 | tr ',' '\n' |
		sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | sed '/^$/d')
	for dep in $deps; do
		[ -f "$(get batch project)/knowledge-base/tasks/$dep/summary.md" ] && continue
		[ -n "$WT" ] && [ -f "$WT/knowledge-base/tasks/$dep/summary.md" ] && continue
		dep_mr=$(get "$dep" mr)
		[ -n "$dep_mr" ] || say wait-dependency "$TASK is Blocked by $dep, which has no summary.md"
		dep_wt=$(get "$dep" worktree)
		dep_state=$(sh "$PROVIDER" status "${dep_wt:-$(get batch project)}" "$dep_mr" 2>/dev/null | sed -n 's/^state=//p' || true)
		[ "$dep_state" = merged ] || say wait-dependency "$TASK is Blocked by $dep; waiting for its MR $dep_mr to merge"
	done
fi

# Each task in `after` shares a path with this one and must be merged before
# this task branches.
for after in $(get "$TASK" after | tr ',' ' '); do
	dep_mr=$(get "$after" mr)
	dep_wt=$(get "$after" worktree)
	[ -n "$dep_mr" ] || say wait-dependency "$after has no MR yet"
	dep_state=$(sh "$PROVIDER" status "${dep_wt:-$(get batch project)}" "$dep_mr" 2>/dev/null | sed -n 's/^state=//p' || true)
	[ "$dep_state" = merged ] || say wait-dependency "$after shares files with this task; waiting for its MR $dep_mr to merge"
done

[ -n "$WT" ] && [ -d "$WT" ] || say prepare "no worktree yet"

last_action=$(get "$TASK" last_action)
case "$last_action" in
/b-implement | /b-test | /b-review | /b-implement-debug | /b-implement-review-fix | /b-ship | publish | fix-ci | fix-review)
	if ! sh "$SCRIPTS/scope-check.sh" "$WT" "$TASK" >/dev/null 2>&1; then
		say blocked "scope: the branch changes files outside the plan"
	fi
	base=$(sh "$SCRIPTS/base-ref.sh" "$WT" "$TASK" 2>/dev/null) ||
		say blocked "checks: no base ref in the worktree"
	base=$(printf '%s' "$base" | cut -f1)
	markdown=$(
		git -C "$WT" -c core.quotePath=false diff --name-only --no-renames "$base" --
		git -C "$WT" -c core.quotePath=false ls-files -o --exclude-standard
		(cd "$WT" && find "knowledge-base/tasks/$TASK" -type f -name '*.md')
	)
	findings=$(printf '%s\n' "$markdown" | LC_ALL=C sort -u | while IFS= read -r path; do
		case "$path" in
		*.md)
			[ -f "$WT/$path" ] || continue
			hits=$(sh "$SCRIPTS/writing-check.sh" "$WT/$path" 2>/dev/null) || true
			[ -n "$hits" ] || continue
			if git -C "$WT" ls-files --error-unmatch -- "$path" >/dev/null 2>&1; then
				ADDED=$(git -C "$WT" diff --no-color --no-ext-diff --no-renames -U0 "$base" -- "$path" | awk '
					/^@@ / {
						match($0, /\+[0-9]+(,[0-9]+)?/)
						split(substr($0, RSTART + 1, RLENGTH - 1), r, ",")
						count = (r[2] == "") ? 1 : r[2]
						for (i = 0; i < count; i++) print r[1] + i
					}
				')
				export ADDED
				hits=$(printf '%s\n' "$hits" | awk -v f="$WT/$path" '
					BEGIN { n = split(ENVIRON["ADDED"], a, "\n"); for (i = 1; i <= n; i++) added[a[i]] = 1 }
					{
						rest = substr($0, length(f) + 2)
						split(rest, p, ":")
						if (p[1] in added) print
					}
				')
			fi
			[ -z "$hits" ] || printf '%s\n' "$hits"
			;;
		esac
	done)
	[ -z "$findings" ] || say "$last_action" "writing: $(printf '%s\n' "$findings" | paste -sd ';' -)"
	;;
esac

line=$(sh "$SCRIPTS/task-list.sh" "$WT" | awk -F'\t' -v t="$TASK" '$1 == t')
[ -n "$line" ] || say blocked "the task folder is missing from the worktree"
state=$(printf '%s' "$line" | cut -f2)
next=$(printf '%s' "$line" | cut -f3)

case "$state" in
on-hold) say blocked "the requirement is on hold" ;;
specified) say blocked "the task has no approved plan" ;;
drafted) say blocked "the plan needs approval again; run $next in the main checkout" ;;
shipped | learned) ;;
*)
	case "$next" in
	/b-implement | /b-test | /b-review | /b-implement-debug | /b-implement-review-fix | /b-ship)
		work "$next" "task-list.sh: $state"
		;;
	*) say blocked "task-list.sh names $next for a $state task" ;;
	esac
	;;
esac

[ -n "$MR" ] || work publish "no MR yet"

status=$(sh "$PROVIDER" status "$WT" "$MR" 2>/dev/null) || say wait-provider "the provider did not answer"
head=$(field "$status" head)
target=$(field "$status" target)

case "$(field "$status" state)" in
merged) say merged "MR $MR merged" ;;
closed) say blocked "MR $MR was closed without a merge" ;;
esac

# A fix made after /b-ship still has to pass the project's tests before
# anything is pushed.
rc=0
sh "$SCRIPTS/test-gate.sh" "$WT" "$TASK" >/dev/null 2>&1 || rc=$?
case $rc in
0) ;;
3) say blocked "no base ref in the worktree; run sh .claude/scripts/base-ref.sh --set . <branch> there" ;;
*)
	if grep -Eq '^> \[!(DANGER|NOTE)\] Fail' "$WT/knowledge-base/tasks/$TASK/test-report.md" 2>/dev/null
	then work /b-implement-debug "the latest test run failed"
	else work /b-test "the test report does not cover the code as it stands"
	fi
	;;
esac
if ! sh "$SCRIPTS/scope-check.sh" "$WT" "$TASK" >/dev/null 2>&1; then
	say blocked "scope: the branch changes files outside the plan"
fi

# Uncommitted work counts only in the plan's paths and the task folder, where
# /b-publish commits it. A file a hook writes elsewhere would never be published.
pending=$(git -C "$WT" -c core.quotePath=false status --porcelain -uall 2>/dev/null | cut -c4- |
	sed 's/^"\(.*\)"$/\1/' | while IFS= read -r p; do
		case "$p" in
		"knowledge-base/tasks/$TASK/"*) echo "$p" ;;
		*) sh "$SCRIPTS/plan-files.sh" "$WT" "$TASK" | grep -Fx -- "$p" || true ;;
		esac
	done)
if [ -n "$pending" ] || [ "$(git -C "$WT" rev-parse HEAD 2>/dev/null)" != "$head" ]; then
	work publish "local work is not on MR $MR yet"
fi

ci=$(field "$status" ci)
case "$ci" in
failed) work fix-ci "failed: $(field "$status" failed)" ;;
pending) say wait-ci "checks still running on ${head%"${head#???????}"}" ;;
none)
	if [ "$(get batch require_ci)" != false ]; then
		pushed=$(get "$TASK" pushed_at)
		limit=$(get batch ci_timeout_minutes)
		now=$(date +%s)
		if [ -n "$pushed" ] && [ -n "$limit" ] && [ $((now - pushed)) -gt $((limit * 60)) ]; then
			say blocked "no CI result $limit minutes after the push"
		fi
		say wait-ci "no pipeline on the MR yet"
	fi
	;;
esac

threads=$(field "$status" threads)
if [ "$(field "$status" review)" = changes ] || [ -n "$threads" ]; then
	if [ -n "$threads" ] && [ "$threads" = "$(get "$TASK" addressed)" ]; then
		say wait-review "fixes pushed; waiting for the reviewer to resolve the threads"
	fi
	work fix-review "open review threads on MR $MR"
fi

[ "$(field "$status" approvals)" = ok ] || say wait-approval "required approvals missing on MR $MR"

merge=$(field "$status" merge)
case "$merge" in
ok) ;;
conflict) say blocked "MR $MR conflicts with $target" ;;
unknown) say wait-provider "the provider is still checking mergeability" ;;
*) say blocked "MR $MR cannot merge: ${merge#blocked:}" ;;
esac

say ready "MR $MR verified at $head"
