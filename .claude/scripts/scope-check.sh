#!/bin/sh
# Tasks built at the same time share one working tree, so a path in the scope
# of another task being built is that task's change.
set -eu

usage="usage: scope-check.sh <project-dir> <task-name> [--only-paths <file>]"
[ $# -eq 2 ] || { [ $# -eq 4 ] && [ "$3" = "--only-paths" ]; } || { echo "$usage" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK=$2
PAGES=$(sh "$SCRIPTS/pages-config.sh" "$PROJECT" dir)
PAGES=${PAGES%/}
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
for other in $(sh "$SCRIPTS/active-tasks.sh" "$PROJECT" 2>/dev/null); do
	[ "$other" = "$TASK" ] && continue
	other_active=1
	sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$other" >> "$TMPD/others" 2>/dev/null || true
done

if [ -n "$ONLY" ]; then
	grep -v '^$' "$ONLY" | sh "$SCRIPTS/baozi-paths.sh" "$PROJECT" | sort -u > "$TMPD/changed" || true
else
	# --no-renames splits a rename into a deletion and an addition, so both paths are
	# checked. A path git still escapes, with a quote, backslash, or newline, is a stray.
	if ! porcelain=$(cd "$PROJECT" \
		&& git -c core.quotePath=false status --porcelain --no-renames -uall); then
		echo "✗ cannot read git status in $PROJECT. Scope cannot be checked" >&2
		exit 2
	fi

	committed=''
	if ! start=$(sh "$SCRIPTS/base-ref.sh" --start "$PROJECT" "$TASK"); then
		echo "  Only uncommitted changes are checked." >&2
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
	} | sed 's/^"\(.*\)"$/\1/' | grep -v '^$' | sh "$SCRIPTS/baozi-paths.sh" "$PROJECT" | sort -u > "$TMPD/changed" || true
fi

sh "$SCRIPTS/session-paths.sh" outside "$PROJECT" "$TASK" < "$TMPD/changed" > "$TMPD/outside" 2>/dev/null || : > "$TMPD/outside"

stray=""
while IFS= read -r path; do
	[ -n "$path" ] || continue
	case "$path" in
	knowledge-base/*|"$PAGES"/*|.claude/plane.yml|.claude/switches.yml) continue ;;
	esac
	if grep -Fxq -- "$path" "$TMPD/declared" "$TMPD/others"; then
		continue
	fi
	if grep -Fxq -- "$path" "$TMPD/outside"; then
		printf '⚠ Written outside this task, so not checked: %s\n' "$path" >&2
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
if [ "$other_active" -eq 0 ]; then
	echo "This is the only task being built, so keep them and record why:"
	echo "  sh .claude/scripts/scope-extend.sh . $TASK \"<why the change needs it>\" <path>..."
else
	echo "Another task is being built in this working tree, so revert them"
	echo "and record each under Scope changes in progress.md."
fi
exit 1
