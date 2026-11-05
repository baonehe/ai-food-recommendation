#!/bin/sh
# Tasks built at the same time share one working tree, so a path in the scope
# of another task being built is that task's change.
set -eu

usage="usage: scope-check.sh <project-dir> <task-name> [--only-paths <file>]"
[ $# -eq 2 ] || { [ $# -eq 4 ] && [ "$3" = "--only-paths" ]; } || { echo "$usage" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK=$2
ONLY=''
if [ $# -eq 4 ]; then
	[ -f "$4" ] || { echo "✗ no such paths file: $4" >&2; exit 2; }
	ONLY=$4
fi

TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT HUP INT TERM

sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$TASK" > "$TMPD/declared"

: > "$TMPD/others"
other_active=0
for dir in "$PROJECT"/knowledge-base/tasks/*/; do
	other=$(basename -- "$dir")
	[ "$other" = "$TASK" ] && continue
	[ -f "$dir/progress.md" ] || continue
	[ -f "$dir/summary.md" ] && continue
	grep -q '^On hold:' "$dir/requirement.md" 2>/dev/null && continue
	other_active=1
	sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$other" >> "$TMPD/others" 2>/dev/null || true
done

if [ -n "$ONLY" ]; then
	grep -v '^$' "$ONLY" | sh "$SCRIPTS/baoos-paths.sh" "$PROJECT" | sort -u > "$TMPD/changed" || true
else
	# --no-renames splits a rename into a deletion and an addition, so both paths are
	# checked. A path git still escapes, with a quote, backslash, or newline, is a stray.
	if ! porcelain=$(cd "$PROJECT" \
		&& git -c core.quotePath=false status --porcelain --no-renames -uall); then
		echo "✗ cannot read git status in $PROJECT. Scope cannot be checked" >&2
		exit 2
	fi

	PROGRESS="$PROJECT/knowledge-base/tasks/$TASK/progress.md"
	start=''
	if [ -f "$PROGRESS" ]; then
		start=$(sed -n 's/.*Started at `\([0-9a-f]\{7,40\}\)`.*/\1/p' "$PROGRESS" | head -n 1)
	fi
	committed=''
	if [ -z "$start" ]; then
		echo "⚠ progress.md records no start commit, so only uncommitted changes are checked" >&2
	elif ! (cd "$PROJECT" && git cat-file -e "$start^{commit}") 2>/dev/null; then
		echo "⚠ start commit $start is not in this repo, so only uncommitted changes are checked" >&2
	elif ! committed=$(cd "$PROJECT" \
		&& git -c core.quotePath=false diff --no-renames --name-only "$start" HEAD); then
		echo "✗ cannot diff $start..HEAD in $PROJECT. Scope cannot be checked" >&2
		exit 2
	fi

	# Whole-line comparisons: splitting on whitespace let the halves of one path
	# match the halves of another, so a stray could pass by sharing a prefix.
	{
		printf '%s\n' "$porcelain" | cut -c4-
		printf '%s\n' "$committed"
	} | sed 's/^"\(.*\)"$/\1/' | grep -v '^$' | sh "$SCRIPTS/baoos-paths.sh" "$PROJECT" | sort -u > "$TMPD/changed" || true
fi

stray=""
while IFS= read -r path; do
	[ -n "$path" ] || continue
	case "$path" in
	knowledge-base/*) continue ;;
	esac
	if grep -Fxq -- "$path" "$TMPD/declared" "$TMPD/others"; then
		continue
	fi
	if [ "$other_active" -eq 0 ] && sh "$SCRIPTS/test-path.sh" "$path"; then
		printf '⚠ Test path outside scope allowed for the only building task: %s\n' "$path" >&2
		continue
	fi
	stray="$stray$path
"
done < "$TMPD/changed"

[ -z "$stray" ] && exit 0

echo "✗ Changes outside the plan's declared scope:"
printf '%s' "$stray" | while IFS= read -r p; do
	[ -n "$p" ] && printf '  ! %s\n' "$p"
done
echo
echo "Either add these to the scope list in plan.md and say why,"
echo "or revert them. Do not widen the scope silently."
exit 1
