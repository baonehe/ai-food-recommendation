#!/bin/sh
# usage: claude-write-guard.sh <project-dir>, reading the hook input on stdin.
# A PreToolUse hook a project wires itself in .claude/settings.local.json, as the
# baozi-assistant guide shows. The shipped settings.json does not run it.
# Fails open: the guard protects against a lost edit, not an attacker, and a
# parse bug that failed closed would block every edit in the session.
set -eu

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,claude-write-guard,*) exit 0 ;; esac

note() { echo "claude-write-guard: $1, allowing the write" >&2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd) || SCRIPTS=''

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
reason="claude-write-guard blocked this write: $shown is owned by Baozi, and .claude/MANIFEST lists $owner. An upgrade keeps an edit to it, and sh .claude/scripts/edited-diff.sh . prints that edit. Record a project fact in knowledge-base/ instead. A change to Baozi itself belongs upstream, in the Baozi repo. To turn this hook off, set BAOZI_DISABLED_HOOKS=claude-write-guard, or add claude-write-guard to disabled-hooks in .claude/switches.yml."
sh "$SCRIPTS/hook-block-log.sh" claude-write-guard ".claude/$rel" 2>/dev/null || true
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
