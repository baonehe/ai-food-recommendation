#!/bin/sh
# A line already in the last commit is never checked: an edit to an old file must
# not force a rewrite of text the edit did not touch.
set -eu

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",${BAOOS_DISABLED_HOOKS:-}," in *,writing-check,*) exit 0 ;; esac

[ $# -eq 1 ] || exit 0
# Resolved before the cd below: $0 may be relative to where the hook started.
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd) || exit 0
CDPATH= cd -- "$1" 2>/dev/null || exit 0

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
case "$EDITED" in
*.md) ;;
*) exit 0 ;;
esac
[ -f "$EDITED" ] || exit 0

# A checker exits 2 when it cannot run, which must not block a save either.
# markdownlint-check.sh exits 2 on every machine without markdownlint-cli2.
prose=$(sh "$SCRIPTS/writing-check.sh" "$EDITED" 2>/dev/null) || true
lint=$(sh "$SCRIPTS/markdownlint-check.sh" "$EDITED" 2>/dev/null) || true
hits=$(printf '%s\n%s\n' "$prose" "$lint" | sed '/^$/d')
[ -n "$hits" ] || exit 0

DIR=$(dirname -- "$EDITED")
if git -C "$DIR" rev-parse --verify -q HEAD >/dev/null 2>&1 &&
	git -C "$DIR" ls-files --error-unmatch -- "$EDITED" >/dev/null 2>&1; then
	ADDED=$(git -C "$DIR" diff --no-color -U0 HEAD -- "$EDITED" | awk '
		/^@@ / {
			match($0, /\+[0-9]+(,[0-9]+)?/)
			split(substr($0, RSTART + 1, RLENGTH - 1), r, ",")
			count = (r[2] == "") ? 1 : r[2]
			for (i = 0; i < count; i++) print r[1] + i
		}
	')
	export ADDED
	hits=$(printf '%s\n' "$hits" | awk -v f="$EDITED" '
		BEGIN { n = split(ENVIRON["ADDED"], a, "\n"); for (i = 1; i <= n; i++) added[a[i]] = 1 }
		{
			rest = substr($0, length(f) + 2)
			split(rest, p, ":")
			if (p[1] in added) print
		}
	')
fi
[ -n "$hits" ] || exit 0

{
	echo "✗ This save broke .claude/rules/writing.md or components.md in a line it added:"
	echo
	printf '%s\n' "$hits" | sed 's/^/  /'
	echo
	echo "Rewrite each line above, then save again. Lines from the last commit"
	echo "are not checked. The writing.md check skips code, inline code, and"
	echo "quotations; an MD rule comes from .claude/rules/baoos.markdownlint.jsonc."
} >&2
# For PostToolUse, exit 2 is the one status whose stderr Claude reads.
exit 2
