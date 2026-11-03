#!/bin/sh
# Fails open on anything it cannot read. scope-check.sh still runs, because a
# Bash mv or cp never reaches this hook.
set -u

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",${BAOOS_DISABLED_HOOKS:-}," in *,scope-guard,*) exit 0 ;; esac

note() { echo "scope-guard-hook: $1, allowing the write" >&2; }

[ $# -eq 1 ] || { note "no project directory given"; exit 0; }
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || { note "cannot enter $1"; exit 0; }
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"
[ -d "$TASKS" ] || exit 0

active=''
active_count=0
for dir in "$TASKS"/*/; do
	[ -f "$dir/progress.md" ] || continue
	[ -f "$dir/summary.md" ] && continue
	grep -q '^On hold:' "$dir/requirement.md" 2>/dev/null && continue
	active="$active $(basename -- "$dir")"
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

case "$rel" in
knowledge-base/*) exit 0 ;;
esac
(cd "$PROJECT" && git check-ignore -q -- "$rel") 2>/dev/null && exit 0

if [ "$active_count" -eq 1 ] && sh "$SCRIPTS/test-path.sh" "$rel"; then exit 0; fi

for task in $active; do
	declared=$(sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$task" 2>/dev/null) || continue
	printf '%s\n' "$declared" | grep -Fxq -- "$rel" && exit 0
done

shown=$(printf '%s' "$rel" | sed 's/\\/\\\\/g; s/"/\\"/g')
tasks=$(printf '%s' "$active" | sed 's/^ //; s/ /, /g')
reason="$shown is outside the plan scope of $tasks. If this write belongs to that task, its scope needs the path first: stop and ask the user whether to add it. If it is unrelated work, the user can allow it."
decision=ask
if [ "$active_count" -eq 1 ]; then
	decision=deny
	reason="$shown is outside the plan scope of $tasks. Leave it unchanged, record the blocked item in progress.md, and return to /b-plan."
fi
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"%s","permissionDecisionReason":"%s"}}\n' "$decision" "$reason"
exit 0
