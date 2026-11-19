#!/bin/sh
set -eu

usage="usage: scope-extend.sh <project-dir> <task-name> <reason> <path>..."
[ $# -ge 4 ] || { echo "$usage" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || { echo "✗ no project directory: $1" >&2; exit 2; }
TASK=$2
REASON=$3
shift 3

case "$TASK" in
'' | */* | *..* | .*) echo "✗ not a task name: $TASK" >&2; exit 2 ;;
esac
case "$REASON" in
'' | *'
'*) echo "✗ the reason must be one non-empty line" >&2; exit 2 ;;
esac
for path in "$@"; do
	case "$path" in
	'' | /* | ../* | */../* | */.. | .. | *'
'*) echo "✗ not a path inside the project: $path" >&2; exit 2 ;;
	esac
done

DIR="$PROJECT/knowledge-base/tasks/$TASK"
PLAN="$DIR/plan.md"
PROGRESS="$DIR/progress.md"

declared=$(sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$TASK") || exit 1

others=''
for other in $(sh "$SCRIPTS/active-tasks.sh" "$PROJECT" 2>/dev/null); do
	[ "$other" = "$TASK" ] || others="$others $other"
done
if [ -n "$others" ]; then
	echo "✗ another task is being built:$others"
	echo "  Two tasks share this working tree, so a path outside the scope stays a stray."
	echo "  Revert it, as .claude/references/scope-check.md says."
	exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
: > "$TMP/new"
for path in "$@"; do
	path=${path#./}
	if printf '%s\n' "$declared" | grep -qxF -- "$path"; then continue; fi
	grep -qxF -- "$path" "$TMP/new" || printf '%s\n' "$path" >> "$TMP/new"
done

if [ ! -s "$TMP/new" ]; then
	echo "✓ every path is already in the scope of $TASK"
	exit 0
fi

awk -v list="$TMP/new" '
	/scope:end/ && !done {
		while ((getline p < list) > 0) print "- `" p "`"
		done = 1
	}
	{ print }
' "$PLAN" > "$TMP/plan"
cp "$TMP/plan" "$PLAN"

if [ -f "$PROGRESS" ]; then
	awk -v list="$TMP/new" -v reason="$REASON" '
		function flush() {
			if (wrote) return
			while ((getline p < list) > 0) print "- `" p "`: added to the scope after the fact. " reason
			wrote = 1
		}
		function blanks() { for (; pending > 0; pending--) print "" }
		function close_section(last) {
			if (!content && pending > 0) { print ""; pending-- }
			flush()
			if (!last && pending == 0) pending = 1
			blanks()
			inside = 0
		}
		/^## / && inside { close_section(0) }
		/^## Scope changes[ \t]*$/ { found = 1; inside = 1; print; next }
		inside && /^[ \t]*$/ { pending++; next }
		inside { blanks(); content = 1 }
		{ print }
		END {
			if (inside) close_section(1)
			if (!found) { print ""; print "## Scope changes"; print ""; flush() }
		}
	' "$PROGRESS" > "$TMP/progress"
	cp "$TMP/progress" "$PROGRESS"
else
	echo "⚠ no progress.md in $DIR, so record the change under Scope changes once it exists" >&2
fi

printf '✓ added to the scope of %s: ' "$TASK"
paste -sd' ' "$TMP/new"
