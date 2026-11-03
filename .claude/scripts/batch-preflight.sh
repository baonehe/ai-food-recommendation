#!/bin/sh
set -u

[ $# -ge 3 ] || { echo "usage: batch-preflight.sh <project-dir> <target|-> <task>..." >&2; exit 2; }
project=$(CDPATH= cd -- "$1" && pwd) || exit 2
target=$2
shift 2
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
failed=0

row() {
	printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$(printf '%s' "$4" | tr '\t\n' '  ')"
	[ "$3" = ok ] || failed=1
}
cfg() { sh "$SCRIPTS/batch-config.sh" "$project" "$1"; }

if [ -n "${ORCA_TERMINAL_HANDLE:-}" ]; then
	row batch orca ok "inside an Orca terminal"
else
	row batch orca fail "this session is not inside an Orca terminal"
fi

if command -v jq >/dev/null 2>&1; then
	row batch jq ok "$(command -v jq)"
else
	row batch jq fail "jq is not installed"
fi

prefix=$(cfg branch_prefix)
case "$prefix" in
*/*) row batch branch-prefix fail "$prefix holds a /, which Orca turns into - in the branch name" ;;
*) row batch branch-prefix ok "$prefix" ;;
esac

if kind=$(sh "$SCRIPTS/batch-provider.sh" kind "$project" 2>&1); then
	case "$kind" in
	github) cli=gh ;;
	*) cli=glab ;;
	esac
	if (cd "$project" && "$cli" auth status) >/dev/null 2>&1; then
		row batch provider ok "$kind, $cli is logged in"
	else
		row batch provider fail "$kind, but $cli auth status failed"
	fi
else
	row batch provider fail "$kind"
fi

[ "$target" != - ] || target=$(cfg target)
if [ -z "$target" ]; then
	target=$(git -C "$project" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
	[ -n "$target" ] || target=main
fi
if git -C "$project" fetch -q origin "$target" 2>/dev/null; then
	row batch target ok "origin/$target at $(git -C "$project" rev-parse --short "origin/$target")"
else
	row batch target fail "cannot fetch origin/$target"
fi

COMMANDS="$project/knowledge-base/operations/commands.md"
suite=""
if [ -f "$COMMANDS" ] && ! grep -q 'kb:unfilled' "$COMMANDS"; then
	suite=$(awk '
		/^## / { inside = ($0 ~ /full suite/); next }
		inside && /full suite:/ {
			sub(/.*full suite:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); print; exit
		}' "$COMMANDS")
fi
case "$suite" in
'' | none | None | *____*) row batch test-command fail "operations/commands.md records no full-suite command; run /b-knowledge operations" ;;
*) row batch test-command ok "$suite" ;;
esac

listing=$(sh "$SCRIPTS/task-list.sh" "$project" 2>/dev/null)
for t in "$@"; do
	state=$(printf '%s\n' "$listing" | awk -F'\t' -v t="$t" '$1 == t { print $2 }')
	if [ "$state" = planned ] || [ "$state" = blocked ]; then
		row "$t" planned ok "$state"
	else
		row "$t" planned fail "${state:-no such task}"
	fi

	out=$(sh "$SCRIPTS/plan-gate.sh" "$project" "$t" 2>&1)
	case $? in
	0) row "$t" plan-gate ok "approved" ;;
	4) row "$t" plan-gate ok "approved, stale: /b-implement checks it against the code" ;;
	*) row "$t" plan-gate fail "$(printf '%s\n' "$out" | head -n 1)" ;;
	esac

	if sh "$SCRIPTS/kb-status.sh" "$project" --gate >/dev/null 2>&1; then
		row "$t" kb-gate ok "every required file is filled"
	else
		row "$t" kb-gate fail "run sh .claude/scripts/kb-status.sh . --gate"
	fi

	branch="$prefix$t"
	if git -C "$project" show-ref --verify --quiet "refs/heads/$branch"; then
		row "$t" branch fail "$branch exists locally"
	elif git -C "$project" ls-remote --exit-code --heads origin "$branch" >/dev/null 2>&1; then
		row "$t" branch fail "$branch exists on origin"
	else
		row "$t" branch ok "$branch is free"
	fi
done

exit "$failed"
