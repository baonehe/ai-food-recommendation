#!/bin/sh
# Never fails the tool call: a check that can break a save defeats the point of
# running as a hook.
set -eu

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,kb-freshness,*) exit 0 ;; esac

[ $# -eq 1 ] || exit 0
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || exit 0

EDITED=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$EDITED" ] || exit 0

case "$EDITED" in
	*/knowledge-base/*) ;;
	*) exit 0 ;;
esac
case "$EDITED" in
	*/knowledge-base/tasks/*) exit 0 ;;
esac

KB="$PROJECT/knowledge-base"
[ -d "$KB" ] || exit 0
[ -f "$EDITED" ] || exit 0

# A relative Markdown link to this file contains this path, however many ../
# prefix it.
REL=${EDITED#*/knowledge-base/}
TODAY=$(date +%F)

STALE=$(mktemp) || exit 0
trap 'rm -f "$STALE"' EXIT INT TERM

find "$KB" -type f -name '*.md' | while IFS= read -r ref; do
	[ "$ref" = "$EDITED" ] && continue
	[ "$ref" = "$KB/README.md" ] && continue
	# Anchored at the root: an API group or module may itself be named "tasks".
	case "$ref" in "$KB"/tasks/*) continue ;; esac
	grep -q -F "$REL" "$ref" 2>/dev/null || continue
	updated=$(grep -m 1 'Updated:' "$ref" 2>/dev/null | grep -o '[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}' | tail -n 1)
	[ "$updated" = "$TODAY" ] && continue
	printf '%s\n' "${ref#"$PROJECT"/}" >> "$STALE"
done

[ -s "$STALE" ] || exit 0

edited_rel=${EDITED#"$PROJECT"/}
count=$(wc -l < "$STALE" | tr -d ' ')
list=$(sed 's/^/- /' "$STALE")

msg="knowledge-base cross-reference check: $count file(s) link to $edited_rel and weren't touched this session:
$list
If their content still matches $edited_rel, this is a false positive. Ignore it. If not: update the referencing file, bump its Updated: date to $TODAY, and refresh its kb:unfilled/kb:n-a marker if the fill state changed."

esc=$(printf '%s\n' "$msg" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{printf "%s\\n", $0}')

printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$esc"
