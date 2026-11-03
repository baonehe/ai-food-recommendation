#!/bin/sh
# Fails open: the guard protects against a lost edit, not an attacker, and a
# parse bug that failed closed would block every edit in the session.
set -eu

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",${BAOOS_DISABLED_HOOKS:-}," in *,claude-write-guard,*) exit 0 ;; esac

note() { echo "claude-write-guard: $1, allowing the write" >&2; }

[ $# -eq 1 ] || { note "no project directory given"; exit 0; }
CDPATH= cd -- "$1" 2>/dev/null || { note "cannot enter $1"; exit 0; }
PROJECT=$(pwd -P)

[ -f .claude/MANIFEST ] || exit 0
# The source repo has shipped-history.sh beside install.sh. A project may have an
# install.sh of its own, but no install copies shipped-history.sh.
[ -f shipped-history.sh ] && [ -f install.sh ] && exit 0

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$EDITED" ] || { note "no file_path in the hook input"; exit 0; }

case "$EDITED" in
/*) ;;
*) EDITED="$PROJECT/$EDITED" ;;
esac

# Resolve the deepest existing directory, so a symlink or a .. cannot hide an
# owned path. The part below it does not exist yet and is kept as written.
dir=$(dirname -- "$EDITED")
rest=$(basename -- "$EDITED")
while [ ! -d "$dir" ]; do
	rest="$(basename -- "$dir")/$rest"
	dir=$(dirname -- "$dir")
done
dir=$(CDPATH= cd -P -- "$dir" 2>/dev/null && pwd) || { note "cannot resolve $EDITED"; exit 0; }
case "$dir" in
/) path="/$rest" ;;
*) path="$dir/$rest" ;;
esac

case "$path" in
"$PROJECT"/.claude/*) rel=${path#"$PROJECT"/.claude/} ;;
*) exit 0 ;;
esac

# No release ships a skill named verify-*, so an upgrade keeps a project's own.
# A ".." would climb out into a shipped skill.
case "$rel" in
*..*) ;;
skills/verify-*/*) exit 0 ;;
esac

owner=''
while IFS= read -r entry; do
	case "$entry" in
	''|'#'*) continue ;;
	esac
	case "$rel" in
	"$entry"|"$entry"/*) owner=$entry; break ;;
	esac
done < .claude/MANIFEST
[ -n "$owner" ] || exit 0

shown=$(printf '%s' ".claude/$rel" | sed 's/\\/\\\\/g; s/"/\\"/g')
reason="$shown is owned by baoOS: .claude/MANIFEST lists $owner, and the next upgrade replaces it, so this edit would be lost. Record a project fact in knowledge-base/ instead. A change to baoOS itself belongs upstream, in the baoOS repo."
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
