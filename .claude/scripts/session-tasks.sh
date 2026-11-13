#!/bin/sh
# usage: session-tasks.sh <project-dir> <agent-type|-> <transcript> [--whole]
# Prints the tasks of knowledge-base/tasks/ that the session belongs to, one per
# line, and nothing when it belongs to none. It always exits 0.
# A session belongs to a task when, in this order:
#   1. the Orca registry has a row of this agent type in this checkout with a task,
#   2. the request names the task,
#   3. a baozi- Skill call in the same turn names it in its args.
# The request is the one that opened the current turn, or with --whole the first
# one in the transcript, which is how a subagent's own transcript reads.
# An agent type of - skips the registry. stop-gate-hook.sh and scope-guard-hook.sh
# share this lookup.
set -u

WHOLE=0
if [ "${4:-}" = --whole ]; then WHOLE=1; set -- "$1" "$2" "$3"; fi
[ $# -eq 3 ] || exit 0
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || exit 0
agent=$2
transcript=$3
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

row_text() {
	jq -r 'try (.message.content | if type == "string" then . else map(select(.type == "text") | .text) | join("\n") end) catch empty' 2>/dev/null
}

context=''
request=''
if [ -f "$transcript" ]; then
	if [ "$WHOLE" -eq 0 ]; then
		context=$(jq -rRn '
			[inputs] as $lines |
			([range(0; $lines | length) as $i |
				($lines[$i] | try fromjson catch null) as $row |
				select($row.type == "user" and $row.isMeta != true and
					($row.message.content | type == "string" or
						(type == "array" and any(.[]; .type == "text")))) |
				$i] | last) as $at |
			if $at == null then "", $lines[] else $lines[$at:][] end
		' "$transcript" 2>/dev/null) || context=''
		request=$(printf '%s\n' "$context" | head -n 1 | row_text)
	else
		context=$(cat "$transcript")
		request=$(jq -rRn '
			[inputs as $line |
				(try ($line | fromjson) catch null) as $row |
				select($row.type == "user" and $row.isMeta != true and
					($row.message.content | type == "string" or
						(type == "array" and any(.[]; .type == "text")))) |
				$line] | .[0] // empty
		' "$transcript" 2>/dev/null | row_text) || request=''
	fi
fi

names() {
	printf '%s\n' "$2" | awk -v name="$1" '
		{
			line = $0
			while ((i = index(line, name)) > 0) {
				before = (i > 1) ? substr(line, i - 1, 1) : ""
				after = substr(line, i + length(name), 1)
				if (before !~ /[A-Za-z0-9_-]/ && after !~ /[A-Za-z0-9_-]/) { found = 1; exit }
				line = substr(line, i + 1)
			}
		}
		END { exit !found }
	'
}

named_in() {
	for dir in "$PROJECT"/knowledge-base/tasks/*/; do
		[ -d "$dir" ] || continue
		name=$(basename -- "$dir")
		if names "$name" "$1"; then printf '%s\n' "$name"; fi
	done
}

assigned=''
if [ "$WHOLE" -eq 0 ] && [ "$agent" != - ]; then
	assigned=$(sh "$SCRIPTS/orca-tabs.sh" list "$PROJECT" 2>/dev/null |
		awk -F '\t' -v role="$agent" -v checkout="$PROJECT" '$2 == role && $3 == checkout && $1 != "-" { print $1 }')
fi
if [ -z "$assigned" ] && [ -n "$request" ]; then
	assigned=$(named_in "$request")
fi
if [ -z "$assigned" ] && [ -n "$context" ]; then
	commands=$(printf '%s\n' "$context" | jq -rRn '
		inputs | (try fromjson catch null) | .message.content? | arrays | .[] |
		select(.type == "tool_use" and .name == "Skill" and ((.input.skill // "") | startswith("baozi-"))) |
		.input.args // empty
	' 2>/dev/null) || commands=''
	[ -z "$commands" ] || assigned=$(named_in "$commands")
fi
[ -z "$assigned" ] || printf '%s\n' "$assigned"
exit 0
