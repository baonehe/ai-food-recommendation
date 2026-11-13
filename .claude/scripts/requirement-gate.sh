#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: requirement-gate.sh <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*)
		echo "✗ /baozi-plan cannot run." >&2
		echo >&2
		echo "Task name must not contain '/' or '..': $2" >&2
		exit 2
		;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REQ="$PROJECT/knowledge-base/tasks/$2/requirement.md"
PARSE="$CLAUDE_DIR/scripts/doc-parse.awk"

if [ ! -f "$REQ" ]; then
	if reason=$(sh "$CLAUDE_DIR/scripts/task-step.sh" "$PROJECT" "$2" requirement 2>/dev/null); then
		echo "✓ The requirement step is skipped by the user: $reason"
		exit 0
	fi
	echo "✗ /baozi-plan cannot run." >&2
	echo >&2
	echo "This task has no requirement.md." >&2
	echo >&2
	echo "  → /baozi-task" >&2
	exit 1
fi

problems=""
add() {
	problems="$problems  ✗ $1
"
}

filled() {
	awk -v part=section -v name="$1" -f "$PARSE" "$REQ" |
		grep -Ev '^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]*(\[[ xX]\])?[[:space:]]*$' |
		grep -q .
}

status=$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$2" requirement)
[ "$status" = Agreed ] \
	|| add "requirement.md status is ${status:-(none)}, not Agreed"
filled 'Questions asked' \
	|| add "## Questions asked is empty: list each question asked and its answer"
filled 'Recorded rules checked' \
	|| add "## Recorded rules checked is empty: name each domain/ page read, or write None: and why"

[ -z "$problems" ] && exit 0

echo "✗ /baozi-plan cannot run."
echo
echo "requirement.md is not ready to plan against:"
printf '%s' "$problems"
sh "$CLAUDE_DIR/scripts/task-step.sh" --note "$PROJECT" "$2" requirement
echo
echo "Why this is blocked: a plan built on a requirement nobody questioned, or"
echo "one that conflicts with a recorded rule, answers the wrong request."
echo
echo "  → /baozi-task"
exit 1
