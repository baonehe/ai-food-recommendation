#!/bin/sh
# Never fails the tool call: a stale dashboard costs less than a save that errors.
set -eu

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,task-dashboard,*) exit 0 ;; esac

[ $# -eq 1 ] || exit 0
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || exit 0

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$EDITED" ] || exit 0

case "$EDITED" in
	*/knowledge-base/tasks/README.md) exit 0 ;;
	*/knowledge-base/tasks/*) ;;
	*) exit 0 ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$CLAUDE_DIR/scripts/task-dashboard.sh" "$PROJECT" >/dev/null 2>&1 || true
exit 0
