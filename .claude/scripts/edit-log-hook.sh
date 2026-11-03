#!/bin/sh
# One check at Stop costs one run per turn, however many files it saved. Exit 0
# always: a log that fails to write only skips a check.
set -u

if [ "${1:-}" = --path ]; then
	sid=$(printf '%s' "${2:-}" | tr -c 'A-Za-z0-9_-' '_' | cut -c1-64)
	printf '%s/baoos-edited-%s.txt\n' "${TMPDIR:-/tmp}" "${sid:-nosession}"
	exit 0
fi

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",${BAOOS_DISABLED_HOOKS:-}," in *,edit-log,*) exit 0 ;; esac

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$EDITED" ] || exit 0
SID=$(printf '%s' "$INPUT" | sed -n 's/.*"session_id" *: *"\([^"]*\)".*/\1/p' | head -n 1)

printf '%s\n' "$EDITED" >> "$(sh "$0" --path "$SID")" 2>/dev/null
exit 0
