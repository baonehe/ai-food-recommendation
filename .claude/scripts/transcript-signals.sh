#!/bin/sh
set -eu

usage() { echo 'usage: transcript-signals.sh <project-dir> <task-name>' >&2; }
[ "${1:-}" = --help ] && { usage; exit 0; }
[ $# -eq 2 ] || { usage; exit 2; }
PROJECT=$(CDPATH= cd -P -- "$1" && pwd) || exit 2
TASK=$2
command -v jq >/dev/null 2>&1 || { echo 'transcript-signals.sh: jq is required' >&2; exit 2; }

if [ -n "${BAOZI_TRANSCRIPTS_DIR:-}${BAOOS_TRANSCRIPTS_DIR:-}" ]; then
	TRANSCRIPTS=${BAOZI_TRANSCRIPTS_DIR:-${BAOOS_TRANSCRIPTS_DIR:-}}
elif [ -n "${CLAUDE_CONFIG_DIR:-}" ]; then
	TRANSCRIPTS=$CLAUDE_CONFIG_DIR/projects
elif [ -n "${HOME:-}" ]; then
	TRANSCRIPTS=$HOME/.claude/projects
else
	exit 0
fi
[ -d "$TRANSCRIPTS" ] || exit 0

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
: > "$TMP/events"
find "$TRANSCRIPTS" -type f -name '*.jsonl' -print | LC_ALL=C sort | while IFS= read -r transcript; do
	grep -qF -- "$TASK" "$transcript" || continue
	cwds=$(jq -rR 'fromjson? | .cwd? // empty' "$transcript" 2>/dev/null | sort -u)
	if [ -n "$cwds" ] && ! printf '%s\n' "$cwds" | grep -qxF -- "$PROJECT"; then
		continue
	fi
	session=$(basename -- "$transcript")
	printf 'session\t%s\n' "$session" >> "$TMP/events"
	jq -rR --arg session "$session" '
		def flat: tostring | gsub("[\\r\\n\\t]+"; " ") | gsub("  +"; " ");
		(input_line_number) as $line | (fromjson?) as $r |
		($r | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")) as $t |
		["tool", ($t.name | flat)] | @tsv,
		(if $t.name == "Read" and ($t.input.file_path? | type) == "string"
		 then ["read", ($t.input.file_path | flat)] | @tsv else empty end),
		(if $t.name == "Bash" and ($t.input.command? | type) == "string"
		 then ["call", "Bash", ($t.input.command | flat)] | @tsv
		 elif $t.name == "Grep" and ($t.input.pattern? | type) == "string"
		 then ["call", "Grep", (($t.input.pattern + " @ " + ($t.input.path // ".")) | flat)] | @tsv
		 elif $t.name == "Glob" and ($t.input.pattern? | type) == "string"
		 then ["call", "Glob", ($t.input.pattern | flat)] | @tsv
		 else empty end),
		(if $t.name == "AskUserQuestion"
		 then $t.input.questions[]?.question? | select(type == "string") |
			["question", $session, ($line | tostring), (flat)] | @tsv
		 else empty end)
	' "$transcript" >> "$TMP/events" 2>/dev/null || true
	jq -rR --arg session "$session" '
		def flat: tostring | gsub("[\\r\\n\\t]+"; " ") | gsub("  +"; " ");
		(fromjson?) as $r |
		($r | select(.type == "result") | .permission_denials[]?) as $d |
		["refused", ($d.tool_name // "unknown" | flat),
		 (($d.tool_input.command // $d.tool_input.file_path // $d.tool_input.path // ($d.tool_input | tostring)) | flat)] | @tsv
	' "$transcript" >> "$TMP/events" 2>/dev/null || true
	jq -rR --arg session "$session" '
		def flat: tostring | gsub("[\\r\\n\\t]+"; " ") | gsub("  +"; " ");
		(input_line_number) as $line | (fromjson?) as $r |
		$r | select(.type == "assistant") | .message.content[]? | select(.type == "text") | .text? |
		select(type == "string") | split("\n")[] | select(test("\\?[[:space:]]*$")) |
		["question", $session, ($line | tostring), (flat)] | @tsv
	' "$transcript" >> "$TMP/events" 2>/dev/null || true
done

safe() {
	printf '%s' "$1" |
		sed -E 's/[Bb]earer[[:space:]]+[^[:space:]]+/Bearer <REDACTED>/g; s/([Tt][Oo][Kk][Ee][Nn]|[Pp][Aa][Ss][Ss][Ww][Oo][Rr][Dd]|[Ss][Ee][Cc][Rr][Ee][Tt]|[Aa][Pp][Ii][_-]?[Kk][Ee][Yy])[=:][^[:space:]]+/\1=<REDACTED>/g' |
		cut -c1-180
}

show_path() {
	case "$1" in
	"$PROJECT"/*) safe "${1#"$PROJECT"/}" ;;
	/*) safe "<external>/$(basename -- "$1")" ;;
	*) safe "$1" ;;
	esac
}

awk -F '\t' '$1 == "session" && !seen[$2]++ { print $2 }' "$TMP/events" | LC_ALL=C sort |
	while IFS= read -r session; do [ -z "$session" ] || printf 'session\t%s\n' "$session"; done

awk -F '\t' '$1 == "tool" { count[$2]++ } END { for (v in count) print count[v] "\t" v }' "$TMP/events" |
	LC_ALL=C sort -k2,2 | while IFS="$(printf '\t')" read -r count name; do
		[ -z "$name" ] || printf 'tool\t%s\t%s\n' "$count" "$(safe "$name")"
	done

awk -F '\t' '$1 == "read" { count[$2]++ } END { for (v in count) if (count[v] > 1) print count[v] "\t" v }' "$TMP/events" |
	LC_ALL=C sort -k1,1nr -k2,2 | while IFS="$(printf '\t')" read -r count path; do
		[ -z "$path" ] || printf 'repeated-read\t%s\t%s\n' "$count" "$(show_path "$path")"
	done

awk -F '\t' '$1 == "call" { key=$2 SUBSEP $3; count[key]++; tool[key]=$2; text[key]=$3 } END { for (v in count) if (count[v] > 1) print count[v] "\t" tool[v] "\t" text[v] }' "$TMP/events" |
	LC_ALL=C sort -k1,1nr -k2,2 -k3,3 | while IFS="$(printf '\t')" read -r count tool detail; do
		[ -z "$tool" ] || printf 'repeated-call\t%s\t%s\t%s\n' "$count" "$(safe "$tool")" "$(safe "$detail")"
	done

awk -F '\t' '$1 == "refused" { key=$2 SUBSEP $3; if (!seen[key]++) print $2 "\t" $3 }' "$TMP/events" |
	LC_ALL=C sort | while IFS="$(printf '\t')" read -r tool detail; do
		[ -z "$tool" ] || printf 'refused\t%s\t%s\n' "$(safe "$tool")" "$(safe "$detail")"
	done

awk -F '\t' '$1 == "question" { key=$2 SUBSEP $4; if (!seen[key]++) print $2 "\t" $3 "\t" $4 }' "$TMP/events" |
	LC_ALL=C sort | while IFS="$(printf '\t')" read -r session line question; do
		[ -z "$question" ] || printf 'question\t%s:%s\t%s\n' "$session" "$line" "$(safe "$question")"
	done
