#!/bin/sh
set -eu

INPUT=$(cat)

hooks_off=$(sh "$(dirname -- "$0")/disabled-list.sh" hook . 2>/dev/null)
case ",$hooks_off," in *,workflow-status,*) exit 0 ;; esac

event=$(printf '%s' "$INPUT" | sed -n 's/.*"hook_event_name" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$event" ] || event=SessionStart
if [ "$event" = UserPromptSubmit ]; then
	printf '%s' "$INPUT" | grep -q '"prompt" *: *" *\(\\n\)* */baozi-' || exit 0
fi

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

out=$(sh "$CLAUDE_DIR/scripts/workflow-status.sh" . 2>/dev/null) || out=""

src=$(printf '%s' "$INPUT" | sed -n 's/.*"source" *: *"\([^"]*\)".*/\1/p' | head -n 1)
if [ "$src" = compact ]; then
	out="${out:+$out
}Context was compacted. Do not run a slash command from before the compaction again unless the user asks for it now. Its arguments are history, not a request."
fi
if [ "$event" = SessionStart ]; then
	case ",$hooks_off," in
	*,code-map,*) ;;
	*)
		map=$(sh "$CLAUDE_DIR/scripts/code-map.sh" . 2>/dev/null) || map=""
		[ -z "$map" ] || out="${out:+$out
}$map"
		;;
	esac
fi
[ -n "$out" ] || exit 0

esc=$(printf '%s\n' "$out" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{printf "%s\\n", $0}')

printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$esc"
