#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: plane-task-facts.sh <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*)
		echo "Task name must not contain '/' or '..': $2" >&2
		exit 2
		;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK=$2
DIR="$PROJECT/knowledge-base/tasks/$TASK"
PARSE="$CLAUDE_DIR/scripts/doc-parse.awk"

[ -d "$DIR" ] || { echo "✗ no such task: $TASK" >&2; exit 1; }

listed=$(sh "$CLAUDE_DIR/scripts/task-list.sh" "$PROJECT" | awk -F'\t' -v t="$TASK" '$1 == t { print; exit }')
state=$(printf '%s\n' "$listed" | cut -f2)
kind=$(printf '%s\n' "$listed" | cut -f4)
[ -n "$state" ] || { echo "✗ task has no artifact yet: $TASK" >&2; exit 1; }

case "$state" in
	specified|drafted|on-hold|blocked) key=state_backlog ;;
	planned) key=state_todo ;;
	implementing|tested|reviewed|shipped) key= ;;
	learned) key=state_done ;;
	*)
		echo "✗ no Plane state for the task state: $state" >&2
		exit 1
		;;
esac

[ -n "$kind" ] || kind=-

hold=-
if [ -f "$DIR/requirement.md" ]; then
	reason=$(sed -n 's/^On hold:[[:space:]]*//p' "$DIR/requirement.md" | head -n 1)
	[ -z "$reason" ] || hold=$reason
fi

target=-
if [ -f "$DIR/requirement.md" ]; then
	found=$(sed -n 's/^Source: \([A-Z][A-Z0-9]*-[0-9][0-9]*\)$/\1/p' "$DIR/requirement.md" | head -n 1)
	[ -z "$found" ] || target=$found
fi

printf 'task\t%s\n' "$TASK"
printf 'state\t%s\n' "$state"
if [ -n "$key" ]; then
	printf 'plane_state\t%s\n' "$(sh "$CLAUDE_DIR/scripts/plane-config.sh" "$PROJECT" "$key")"
else
	printf 'plane_state\t-\n'
fi
printf 'external_id\t%s\n' "$TASK"
printf 'kind\t%s\n' "$kind"
printf 'hold\t%s\n' "$hold"
printf 'target\t%s\n' "$target"

for entry in requirement:/baozi-task plan:/baozi-plan progress:/baozi-implement test-report:/baozi-test review:/baozi-review summary:/baozi-handover lesson-learned:/baozi-learn; do
	name=${entry%%:*}
	cmd=${entry#*:}
	[ -f "$DIR/$name.md" ] || continue
	if [ "$name" = summary ]; then
		case "$kind" in
			quick) cmd=/baozi-quick-change ;;
			investigation|prototype) cmd=/baozi-task ;;
		esac
	fi
	status=$(awk -v part=status -f "$PARSE" "$DIR/$name.md" | sed 's/^\[![A-Za-z]*\][[:space:]]*//')
	[ -n "$status" ] || status=-
	sum=$(cd "$DIR" && cksum "$name.md" | awk '{ print $1, $2 }')
	printf 'artifact\t%s\t%s\t%s\t%s\n' "$name.md" "$cmd" "$status" "$sum"
done
