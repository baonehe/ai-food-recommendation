#!/bin/sh
# Advisory only and fails open: any error is swallowed, and the save that just
# happened is never blocked.
set -eu

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",${BAOOS_DISABLED_HOOKS:-}," in *,checklist-gate,*) exit 0 ;; esac

[ $# -eq 1 ] || exit 0
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || exit 0
CLAUDE_DIR="$PROJECT/.claude"

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$EDITED" ] || exit 0
[ -f "$EDITED" ] || exit 0

msg=""

case "$EDITED" in
*/knowledge-base/tasks/*/review.md)
	task=$(basename -- "$(dirname -- "$EDITED")")
	if out=$(sh "$CLAUDE_DIR/scripts/review-gate.sh" "$PROJECT" "$task" 2>&1); then
		out=""
	fi
	[ -n "$out" ] && msg="$out"
	;;
esac

# Pending tasks come from plan-progress.sh, the source plans-status.sh stamps,
# never from the file's own Status: line.
if [ -z "$msg" ]; then
	base=$(basename -- "$EDITED")
	yml=$(find "$PROJECT" -maxdepth 4 -name 'plans.yml' -not -path '*/.claude/*' 2>/dev/null | head -n 1)
	if [ -n "$yml" ] && grep -q -F "$base" "$yml" 2>/dev/null; then
		progress=$(sh "$CLAUDE_DIR/scripts/plan-progress.sh" "$EDITED" 2>/dev/null) || progress=""
		pending=$(printf '%s\n' "$progress" | awk -F'\t' '$3=="pending"{print "- Task " $1 ": " $2}')
		if [ -n "$pending" ]; then
			msg="plan-progress.sh reports pending task(s) in $base:
$pending
Run \`sh .claude/scripts/plans-status.sh --write $yml\` to resync its Status line once these are done. The scripts own derived state, not a hand edit."
		fi
	fi
fi

[ -n "$msg" ] || exit 0

esc=$(printf '%s\n' "$msg" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{printf "%s\\n", $0}')

printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$esc"
