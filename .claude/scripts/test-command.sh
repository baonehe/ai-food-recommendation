#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: test-command.sh <project-dir> <task-name>" >&2; exit 2; }
case "$2" in
''|*[!A-Za-z0-9_-]*) echo "Invalid task name: $2" >&2; exit 2 ;;
esac
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK="$PROJECT/knowledge-base/tasks/$2"
COMMANDS="$PROJECT/knowledge-base/operations/commands.md"

if [ -f "$TASK/test-report.md" ] && awk -v html_comment_filter=1 -f "$SCRIPTS/html-comment.awk" "$TASK/test-report.md" |
	grep -qE '^Waived:[[:space:]]*[^[:space:]]'; then
	exit 0
fi
if sh "$SCRIPTS/task-step.sh" "$PROJECT" "$2" test > /dev/null 2>&1; then
	exit 0
fi

normalize() {
	awk '
		{
			gsub(/^[ \t]+|[ \t]+$/, "")
			if (substr($0, 1, 1) == "`") {
				value = substr($0, 2)
				end = index(value, "`")
				if (!end) exit
				$0 = substr(value, 1, end - 1)
			}
			if ($0 == "" || /\{\{|____|kb:unfilled/ || tolower($0) ~ /^(none|n\/a|todo|tbd|command here|waived)([.:]|$)/) exit
			print
			exit
		}
	'
}

COMMAND=
if [ -f "$COMMANDS" ]; then
	COMMAND=$(awk -v html_comment_filter=1 -f "$SCRIPTS/html-comment.awk" "$COMMANDS" |
		awk '/^[ \t]*full suite:/ { sub(/^[ \t]*full suite:[ \t]*/, ""); print; exit }' | normalize)
fi
if [ -z "$COMMAND" ] && [ -f "$TASK/plan.md" ]; then
	COMMAND=$(awk -v part=section -v name='Answered up front' -f "$SCRIPTS/doc-parse.awk" "$TASK/plan.md" |
		awk '/^- Tests:/ { sub(/^- Tests:[ \t]*/, ""); print; exit }' | normalize)
fi
if [ -z "$COMMAND" ]; then
	echo "No full-suite command is recorded in operations/commands.md or the plan's Answered up front Tests field." >&2
	echo '  → /baozi-knowledge operations' >&2
	exit 1
fi
printf '%s\n' "$COMMAND"
