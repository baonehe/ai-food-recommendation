#!/bin/sh
set -u

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case "${1:-}" in
--subagent) project_arg=${2:-.} ;;
*) project_arg=${1:-.} ;;
esac
case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "$project_arg" 2>/dev/null)," in *,stop-gate,*) exit 0 ;; esac

note() { echo "stop-gate-hook: $1" >&2; }

field() { printf '%s' "$INPUT" | sed -n "s/.*\"$1\" *: *\"\([^\"]*\)\".*/\1/p" | head -n 1; }

main=false
agent=''
if [ "${1:-}" = --subagent ]; then
	shift
else
	[ "$(field hook_event_name)" = Stop ] || exit 0
	agent=$(field agent_type)
	case "$agent" in
	baozi-coder|baozi-debugger) main=true ;;
	*) exit 0 ;;
	esac
fi

[ $# -eq 1 ] || { note "no project directory given"; exit 0; }
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || { note "cannot enter $1"; exit 0; }
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

case "$INPUT" in
# A second stop in the same chain is never blocked, so one turn is blocked at most once.
*'"stop_hook_active":true'*|*'"stop_hook_active": true'*) exit 0 ;;
esac

# A check's colour codes and other control characters are dropped, because
# JSON forbids them raw.
ESC=$(printf '\033')
block() {
	reason=$(printf '%s' "$1" | sed "s/$ESC\\[[0-9;]*[A-Za-z]//g" | tr -d '\000-\010\013-\037' |
		sed 's/\\/\\\\/g; s/"/\\"/g; s/	/\\t/g' | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }')
	printf '{"decision":"block","reason":"%s"}\n' "$reason"
	exit 0
}

transcript=$(field agent_transcript_path)
[ -n "$transcript" ] || transcript=$(field transcript_path)
[ -f "$transcript" ] || { note "no agent transcript to find the task in"; exit 0; }
if [ "$main" = true ]; then
	assigned=$(sh "$SCRIPTS/session-tasks.sh" "$PROJECT" "$agent" "$transcript")
else
	assigned=$(sh "$SCRIPTS/session-tasks.sh" "$PROJECT" - "$transcript" --whole)
fi
[ -n "$assigned" ] || { note "no assigned task in the Orca registry, the request, or a baozi- command, so no task is checked"; exit 0; }
assigned=$(printf '%s\n' "$assigned" | tr '\n' ' ')

problems=''
for dir in "$PROJECT"/knowledge-base/tasks/*/; do
	task=$(basename -- "$dir")
	case " $assigned " in *" $task "*) ;; *) continue ;; esac
	sh "$SCRIPTS/task-active.sh" "$PROJECT" "$task" 2>/dev/null || continue
	if [ -f "$dir/plan.md" ] || ! sh "$SCRIPTS/task-step.sh" "$PROJECT" "$task" plan >/dev/null 2>&1; then
		scope_err=$(mktemp 2>/dev/null) || scope_err=/dev/null
		scope_rc=0
		stray=$(sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$task" 2>"$scope_err") || scope_rc=$?
		if [ "$scope_rc" -ne 0 ]; then
			if [ -n "$stray" ]; then
				problems="$problems$stray
"
			else
				why=$(cat "$scope_err" 2>/dev/null)
				problems="${problems}Scope check of $task failed with exit $scope_rc: ${why:-no message}
"
			fi
		fi
		[ "$scope_err" = /dev/null ] || rm -f "$scope_err"
	fi
	open=$(awk -v part=open -f "$SCRIPTS/breakdown.awk" "$dir/progress.md")
	if [ -n "$open" ]; then
		problems="${problems}Unticked items in $task/progress.md:
$open
"
	fi
done
[ -z "$problems" ] && exit 0
sh "$SCRIPTS/hook-block-log.sh" stop-gate "${assigned% }" 2>/dev/null || true
block "stop-gate blocked this stop. Finish or report what is blocking each item below, then stop.

$problems
To turn this hook off, set BAOZI_DISABLED_HOOKS=stop-gate, or add stop-gate to disabled-hooks in .claude/switches.yml."
