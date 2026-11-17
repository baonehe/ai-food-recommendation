#!/bin/sh
# Fails open on anything it cannot read. scope-check.sh still runs, because a
# Bash mv or cp never reaches this hook.
set -u

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,scope-guard,*) exit 0 ;; esac

note() { echo "scope-guard-hook: $1, allowing the write" >&2; }

[ $# -eq 1 ] || { note "no project directory given"; exit 0; }
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || { note "cannot enter $1"; exit 0; }
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"
[ -d "$TASKS" ] || exit 0

active=''
active_count=0
for name in $(sh "$SCRIPTS/active-tasks.sh" "$PROJECT" 2>/dev/null); do
	if [ ! -f "$TASKS/$name/plan.md" ] && sh "$SCRIPTS/task-step.sh" "$PROJECT" "$name" plan >/dev/null 2>&1; then continue; fi
	active="$active $name"
	active_count=$((active_count + 1))
done
[ -n "$active" ] || exit 0

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$EDITED" ] || { note "no file_path in the hook input"; exit 0; }
case "$EDITED" in
/*) ;;
*) EDITED="$PROJECT/$EDITED" ;;
esac

# Resolve the deepest directory that exists, so a symlink or a .. cannot
# pass a path off as another. The part below it may not exist yet.
dir=$(dirname -- "$EDITED")
rest=$(basename -- "$EDITED")
while [ ! -d "$dir" ]; do
	rest="$(basename -- "$dir")/$rest"
	dir=$(dirname -- "$dir")
done
dir=$(CDPATH= cd -P -- "$dir" 2>/dev/null && pwd) || { note "cannot resolve $EDITED"; exit 0; }
case "$dir" in
"$PROJECT") rel=$rest ;;
"$PROJECT"/*) rel="${dir#"$PROJECT"/}/$rest" ;;
*) exit 0 ;;
esac

field() { printf '%s' "$INPUT" | sed -n "s/.*\"$1\" *: *\"\([^\"]*\)\".*/\1/p" | head -n 1; }

held=''
held_known=false
resolve_held() {
	[ "$held_known" = false ] || return 0
	held_known=true
	agent=$(field agent_type)
	role=false
	case "$agent" in
	baozi-coder|baozi-debugger|baozi-planner|baozi-tester|baozi-reviewer|baozi-shipper) role=true ;;
	esac
	transcript=$(field agent_transcript_path)
	[ -n "$transcript" ] || transcript=$(field transcript_path)
	for task in $(sh "$SCRIPTS/session-tasks.sh" "$PROJECT" "${agent:--}" "$transcript" 2>/dev/null); do
		case " $active " in *" $task "*) held="$held $task" ;; esac
	done
	[ -n "$held" ] || { [ "$role" = true ] && held=$active; }
	return 0
}

ignored=false
(cd "$PROJECT" && git check-ignore -q -- "$rel") 2>/dev/null && ignored=true
if [ "$ignored" = false ]; then
	tracked=0
	(cd "$PROJECT" && git ls-files --error-unmatch -- "$rel") >/dev/null 2>&1 || tracked=$?
	if [ "$tracked" -eq 1 ]; then
		resolve_held
		session=$(field session_id)
		for owner in ${held:--}; do
			sh "$SCRIPTS/session-paths.sh" add "$PROJECT" "$rel" "$owner" "${session:--}" 2>/dev/null || true
		done
	fi
fi

case "$rel" in
knowledge-base/*) exit 0 ;;
esac
[ "$ignored" = false ] || exit 0

if [ "$active_count" -eq 1 ] && sh "$SCRIPTS/test-path.sh" "$rel"; then exit 0; fi

for task in $active; do
	declared=$(sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$task" 2>/dev/null) || continue
	printf '%s\n' "$declared" | grep -Fxq -- "$rel" && exit 0
done

resolve_held
if [ -z "$held" ]; then
	tasks=$(printf '%s' "$active" | sed 's/^ //; s/ /, /g')
	note "$rel is outside the plan scope of $tasks, but this session is not a role of it"
	exit 0
fi

shown=$(printf '%s' "$rel" | sed 's/\\/\\\\/g; s/"/\\"/g')
tasks=$(printf '%s' "$held" | sed 's/^ //; s/ /, /g')
plans=$(printf '%s' "$held" | sed 's|^ ||; s| |/plan.md, knowledge-base/tasks/|g')
plans="knowledge-base/tasks/$plans/plan.md"
off="To turn this hook off, set BAOZI_DISABLED_HOOKS=scope-guard, or add scope-guard to disabled-hooks in .claude/switches.yml."
add="To take the path into the scope, add $shown to the scope list in $plans."
decision=ask
reason="scope-guard asks before this write: $shown is outside the plan scope of $tasks. If this write belongs to that task, stop and ask the user whether to add it. If it is unrelated work, the user can allow it. $add $off"
if [ "$active_count" -eq 1 ]; then
	decision=deny
	extend="sh .claude/scripts/scope-extend.sh . $tasks \\\"<why the change needs it>\\\" $shown"
	reason="scope-guard blocked this write: $shown is outside the plan scope of $tasks. A coder or debugger whose change needs this path runs $extend and then writes again, as .claude/references/scope-check.md says. If scope-extend.sh exits 1 because another task is being built, leave the path unchanged, record it under Scope changes in progress.md, and return to /baozi-plan. Any other role leaves the path unchanged. $off"
fi
sh "$SCRIPTS/hook-block-log.sh" scope-guard "$rel" 2>/dev/null || true
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"%s","permissionDecisionReason":"%s"}}\n' "$decision" "$reason"
exit 0
