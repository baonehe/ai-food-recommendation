#!/bin/sh
set -eu

[ $# -ge 3 ] || { echo "usage: task-split.sh <project-dir> <source> <child>..." >&2; exit 2; }

PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"
SOURCE=$2
shift 2
for task in "$SOURCE" "$@"; do
	case "$task" in
	''|*[!A-Za-z0-9_-]*) echo "Invalid task name: $task" >&2; exit 2 ;;
	esac
	[ -d "$TASKS/$task" ] || { echo "No such task: $task" >&2; exit 2; }
done
for child in "$@"; do
	[ "$child" != "$SOURCE" ] || { echo "The source cannot be its own child" >&2; exit 2; }
done
REQUIREMENT="$TASKS/$SOURCE/requirement.md"
[ -f "$REQUIREMENT" ] || { echo "No source requirement: $SOURCE" >&2; exit 2; }

TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
awk -v hold="On hold: split into $*" '
	/^On hold:/ { if (!found++) print hold; next }
	{ print }
	END { if (!found) print "\n" hold }
' "$REQUIREMENT" > "$TMP"
cat "$TMP" > "$REQUIREMENT"
