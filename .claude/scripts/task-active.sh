#!/bin/sh
set -u

[ $# -eq 2 ] || { echo "usage: task-active.sh <project-dir> <task-name>" >&2; exit 2; }
case "$2" in
'' | *[!A-Za-z0-9_-]*) echo "Invalid task name: $2" >&2; exit 2 ;;
esac
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DIR="$1/knowledge-base/tasks/$2"

[ -f "$DIR/progress.md" ] || exit 1
grep -q '^On hold:' "$DIR/requirement.md" 2>/dev/null && exit 1
if [ ! -f "$DIR/summary.md" ]; then
	for pair in requirement:requirement.md plan:plan.md test:test-report.md review:review.md ship:summary.md; do
		[ -f "$DIR/${pair#*:}" ] && continue
		sh "$SCRIPTS/task-step.sh" "$1" "$2" "${pair%%:*}" >/dev/null 2>&1 || exit 0
	done
	exit 1
fi
[ "$(sh "$SCRIPTS/task-step.sh" --status "$1" "$2" ship)" != Merged ] || exit 1
[ -f "$DIR/feedback.md" ] || exit 1

awk '
	function cells(line, out,    n, i) {
		gsub(/\\\|/, "\001", line)
		n = split(line, out, "|")
		for (i = 1; i <= n; i++) gsub(/^[ \t]+|[ \t]+$/, "", out[i])
		return n
	}
	!/^\|/ { col = 0; next }
	!col {
		n = cells($0, head)
		for (i = 1; i <= n; i++) if (head[i] == "Status") col = i
		next
	}
	{ cells($0, row); if (row[col] == "open") { found = 1; exit } }
	END { exit !found }
' "$DIR/feedback.md"
