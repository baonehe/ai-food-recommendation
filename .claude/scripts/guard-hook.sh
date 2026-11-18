#!/bin/sh
# Fails open: a guard that failed closed would block every call in the session.
# An extended regex has no backreferences, so grep runs in linear time.
set -u

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,guard,*) exit 0 ;; esac

note() { echo "guard-hook: $1" >&2; }

[ $# -eq 1 ] || { note "no project directory given, allowing the call"; exit 0; }
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || { note "cannot enter $1, allowing the call"; exit 0; }
CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

# A character scan: a value holds escaped quotes, and a nested-star regex
# over a long command can backtrack for seconds.
json_string() {
	printf '%s' "$INPUT" | awk -v key="$1" '
		{ s = s (NR > 1 ? "\n" : "") $0 }
		END {
			pat = "\"" key "\""
			while ((i = index(s, pat)) > 0) {
				before = i > 1 ? substr(s, i - 1, 1) : ""
				s = substr(s, i + length(pat))
				if (before == "\\") continue
				if (!match(s, /^[ \t\r\n]*:[ \t\r\n]*"/)) continue
				s = substr(s, RLENGTH + 1)
				out = ""
				while ((j = match(s, /["\\]/)) > 0) {
					out = out substr(s, 1, j - 1)
					if (substr(s, j, 1) == "\"") { print out; exit }
					c = substr(s, j + 1, 1)
					if (c == "n") out = out "\n"
					else if (c == "t") out = out "\t"
					else if (c == "u") out = out "\\u"
					else out = out c
					s = substr(s, j + 2)
				}
				exit
			}
		}'
}

tool=$(json_string tool_name)
case "$tool" in
Bash) event=bash ;;
Write|Edit|MultiEdit) event=file ;;
*) exit 0 ;;
esac

TMP=$(mktemp -d) || exit 0
trap 'rm -rf "$TMP"' EXIT INT TERM

if [ "$event" = bash ]; then
	json_string command > "$TMP/command"
else
	json_string file_path > "$TMP/file_path"
	printf '%s\n' "${INPUT#*\"tool_input\"}" | sed 's/"file_path" *: *"[^"]*"//' > "$TMP/content"
fi
file_path=$(cat "$TMP/file_path" 2>/dev/null)
case "$file_path" in
''|/*) ;;
*) file_path="$PROJECT/$file_path" ;;
esac

parse() {
	awk '
		NR == 1 { if ($0 != "---") exit 1; front = 1; next }
		front && $0 == "---" { front = 0; done = 1; next }
		front {
			if ($0 ~ /^[ \t]*(#.*)?$/) next
			if (!match($0, /^[a-z_]+:[ \t]*/)) exit 1
			key = substr($0, 1, index($0, ":") - 1)
			val = substr($0, RLENGTH + 1)
			sub(/[ \t]+$/, "", val)
			if (val ~ /^".*"$/ || val ~ /^\047.*\047$/) val = substr(val, 2, length(val) - 2)
			printf "%s\t%s\n", key, val
			next
		}
		done && !started && /^# / { started = 1; next }
		done { started = 1; body = body (body == "" ? "" : "\\n") $0 }
		END {
			if (!done) exit 1
			gsub(/^(\\n)+|(\\n)+$/, "", body)
			printf "body\t%s\n", body
		}
	' "$1"
}

field() { awk -F'\t' -v k="$2" '$1 == k { print substr($0, length(k) + 2); exit }' "$1"; }

check() {
	f=$1
	parse "$f" > "$TMP/rule" 2>/dev/null || { note "$f: no frontmatter between --- lines, skipped"; return; }
	bad=$(awk -F'\t' '$1 !~ /^(name|event|action|pattern|unless|field|if_exists|enabled|body)$/ { print $1 }' "$TMP/rule" | head -n 1)
	[ -z "$bad" ] || { note "$f: unknown key '$bad', skipped"; return; }

	name=$(field "$TMP/rule" name)
	[ -n "$name" ] || { note "$f: no name, skipped"; return; }
	if grep -qxF -- "$name" "$TMP/seen" 2>/dev/null; then return; fi
	printf '%s\n' "$name" >> "$TMP/seen"

	case "$(field "$TMP/rule" enabled)" in
	''|true) ;;
	false) return ;;
	*) note "$f: enabled is neither true nor false, skipped"; return ;;
	esac
	if [ "$2" = shipped ]; then
		case ",$guards_off," in *,"$name",*) return ;; esac
	fi

	rule_event=$(field "$TMP/rule" event)
	case "$rule_event" in
	bash|file) ;;
	*) note "$f: event must be bash or file, skipped"; return ;;
	esac
	action=$(field "$TMP/rule" action)
	case "$action" in
	'') action=warn ;;
	warn|block) ;;
	*) note "$f: action must be warn or block, skipped"; return ;;
	esac
	pattern=$(field "$TMP/rule" pattern)
	[ -n "$pattern" ] || { note "$f: no pattern, skipped"; return; }
	printf '' | grep -E -- "$pattern" > /dev/null 2>&1
	[ $? -le 1 ] || { note "$f: pattern is not a valid extended regex, skipped"; return; }
	unless=$(field "$TMP/rule" unless)
	if [ -n "$unless" ]; then
		printf '' | grep -E -- "$unless" > /dev/null 2>&1
		[ $? -le 1 ] || { note "$f: unless is not a valid extended regex, skipped"; return; }
	fi
	message=$(field "$TMP/rule" body)
	[ -n "$message" ] || { note "$f: no message after the frontmatter, skipped"; return; }

	subject=$(field "$TMP/rule" field)
	case "$rule_event:$subject" in
	bash:|bash:command) subject=command ;;
	file:) subject=file_path ;;
	file:file_path|file:content) ;;
	*) note "$f: field $subject does not fit event $rule_event, skipped"; return ;;
	esac
	if_exists=$(field "$TMP/rule" if_exists)
	case "$if_exists" in
	''|false|true) ;;
	*) note "$f: if_exists is neither true nor false, skipped"; return ;;
	esac

	[ "$rule_event" = "$event" ] || return
	if [ "$if_exists" = true ]; then
		[ -n "$file_path" ] && { [ -e "$file_path" ] || [ -L "$file_path" ]; } || return
	fi
	grep -qE -- "$pattern" "$TMP/$subject" 2>/dev/null || return
	if [ -n "$unless" ] && [ "$(awk 'END { print NR }' "$TMP/$subject")" -le 1 ] \
		&& grep -qE -- "$unless" "$TMP/$subject" 2>/dev/null; then
		return
	fi

	if [ "$action" = block ]; then
		if [ "$2" = shipped ]; then
			off="To turn this rule off, set BAOZI_DISABLED_GUARDS=$name, or add $name to disabled-guards in .claude/switches.yml."
		else
			off="To turn this rule off, set enabled: false in ${f#"$PROJECT"/}."
		fi
		printf '**[%s]** %s\\n%s\\n\\n' "$name" "$message" "$off" >> "$TMP/$action"
		return
	fi
	printf '**[%s]** %s\\n\\n' "$name" "$message" >> "$TMP/$action"
}

guards_off=$(sh "$CLAUDE_DIR/scripts/disabled-list.sh" guard "$PROJECT" 2>/dev/null)

# Project rules first, so one with a shipped rule's name replaces it.
for dir in "$PROJECT/knowledge-base/guards" "$CLAUDE_DIR/guards"; do
	[ -d "$dir" ] || continue
	origin=project
	[ "$dir" = "$CLAUDE_DIR/guards" ] && origin=shipped
	for f in "$dir"/*.md; do
		[ -f "$f" ] || continue
		check "$f" "$origin"
	done
done

# The text already carries \n as two characters, so only quotes, other
# backslashes, and tabs need escaping.
json() { printf '%s' "$1" | sed 's/\\\([^n]\)/\\\\\1/g; s/"/\\"/g; s/	/\\t/g' | tr -d '\n'; }

if [ -s "$TMP/block" ]; then
	reason=$(json "$(cat "$TMP/block")")
	if [ "$event" = bash ]; then detail=$(cat "$TMP/command"); else detail=$file_path; fi
	sh "$CLAUDE_DIR/scripts/hook-block-log.sh" guard "$detail" 2>/dev/null || true
	printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"guard-hook blocked this call.\\n\\n%sTo turn this whole hook off, set BAOZI_DISABLED_HOOKS=guard, or add guard to disabled-hooks in .claude/switches.yml."}}\n' "$reason"
elif [ -s "$TMP/warn" ]; then
	context=$(json "$(cat "$TMP/warn")")
	printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"A guard rule matched this call. It is allowed, but read this first.\\n\\n%s"}}\n' "$context"
fi
exit 0
