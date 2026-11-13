#!/bin/sh
set -u

INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,format,*) exit 0 ;; esac

[ $# -eq 1 ] || exit 0
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || exit 0
COMMANDS="$PROJECT/knowledge-base/operations/commands.md"
[ -f "$COMMANDS" ] || exit 0

FILE=$(printf '%s' "$INPUT" | sed -n 's/.*"file_path" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$FILE" ] && [ -f "$FILE" ] || exit 0
case "$FILE" in
"$PROJECT"/.claude/* | "$PROJECT"/knowledge-base/*) exit 0 ;;
"$PROJECT"/*) ;;
*) exit 0 ;;
esac

command=$(awk '
	/^## / { inside = ($0 ~ /lint/); next }
	inside && /^[[:space:]]*format one file[^:]*:/ {
		sub(/^[[:space:]]*format one file[^:]*:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); print; exit
	}
' "$COMMANDS")
case "$command" in '' | none | None | *____*) exit 0 ;; esac
case "$command" in *'{file}'*) ;; *) exit 0 ;; esac

script=$(printf '%s' "$command" | sed 's/{file}/"$1"/g')
limit=''
command -v timeout >/dev/null 2>&1 && limit='timeout 20'
cd "$PROJECT" || exit 0
$limit sh -c "$script" format-hook "$FILE" >/dev/null 2>&1 || true
exit 0
