#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
usage: feedback-intake.sh <project-dir> <task-name> (--mr <id> | --chat "<text>")

Creates feedback.md through task-doc.sh when it is missing, then appends
one open row per new thread or chat comment. Prints each row it adds.

Exit codes: 0 done · 1 git-host.sh failed or the task folder is missing · 2 usage
EOF
	exit 2
}

[ $# -eq 4 ] || usage
PROJECT=$1
TASK=$2
MODE=$3
VALUE=$4
case "$TASK" in
'' | */* | *..*) usage ;;
esac
case "$MODE" in
--mr) [ -n "$VALUE" ] || usage; MR=$VALUE ;;
--chat) MR=none ;;
*) usage ;;
esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DIR="$PROJECT/knowledge-base/tasks/$TASK"
if [ ! -d "$DIR" ]; then
	echo "no task folder: $DIR" >&2
	exit 1
fi
DOC="$DIR/feedback.md"
WORK=$(mktemp -d "$DIR/.feedback-intake.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
: > "$WORK/threads"
SOURCE=chat
if [ "$MODE" = --mr ]; then
	SOURCE=$(sh "$SCRIPTS/git-host.sh" kind "$PROJECT") || exit 1
	sh "$SCRIPTS/git-host.sh" threads "$PROJECT" "$VALUE" > "$WORK/threads" || exit 1
fi
if [ ! -f "$DOC" ]; then
	sh "$SCRIPTS/task-doc.sh" "$PROJECT" "$TASK" feedback "MR=$MR" > /dev/null
fi

FI_MODE=$MODE FI_VALUE=$VALUE FI_SOURCE=$SOURCE awk '
	function escape(value,    out, i, char) {
		out = ""
		for (i = 1; i <= length(value); i++) {
			char = substr(value, i, 1)
			if (char == "|") out = out "\\|"
			else if (char == "\n") out = out " "
			else if (char != "\r") out = out char
		}
		return out
	}
	function row(id, author, where, body,    key) {
		key = escape(id)
		if (key in seen) return
		seen[key] = 1
		print "| " key " | " escape(ENVIRON["FI_SOURCE"]) " | " escape(author) " | " escape(where) " |  | open |  | " escape(body) " |"
	}
	FNR == NR {
		if ($0 == "| Id | Source | From | Where | Kind | Status | Commit | Comment |") table = 1
		else if (table && /^\| /) {
			cell = substr($0, 3)
			seen[substr(cell, 1, index(cell, " |") - 1)] = 1
		} else table = 0
		next
	}
	{
		tab = index($0, "\t")
		if (!tab) next
		id = substr($0, 1, tab - 1)
		text = substr($0, tab + 1)
		if (text ~ /^review /) {
			text = substr(text, 8)
			delimiter = " requested changes: "
			at = index(text, delimiter)
			author = substr(text, 1, at - 1)
			where = "-"
		} else if (text ~ /^comment [^ :]+: /) {
			text = substr(text, 9)
			delimiter = ": "
			at = index(text, delimiter)
			author = substr(text, 1, at - 1)
			where = "-"
		} else {
			match(text, /:([0-9]+|-) /)
			end = RSTART + RLENGTH - 1
			where = substr(text, 1, end - 1)
			text = substr(text, end + 1)
			delimiter = ": "
			at = index(text, delimiter)
			author = substr(text, 1, at - 1)
		}
		row(id, author, where, substr(text, at + length(delimiter)))
	}
	END {
		if (ENVIRON["FI_MODE"] == "--chat") {
			n = 1
			while (("chat-" n) in seen) n++
			row("chat-" n, "user", "-", ENVIRON["FI_VALUE"])
		}
	}
' "$DOC" "$WORK/threads" > "$WORK/rows"

[ -s "$WORK/rows" ] || exit 0
FI_ROWS="$WORK/rows" awk '
	function append(    line) {
		while ((getline line < ENVIRON["FI_ROWS"]) > 0) print line
		close(ENVIRON["FI_ROWS"])
		added = 1
	}
	{
		if (table && $0 !~ /^\|/) {
			append()
			table = 0
		}
		print
		if ($0 == "| Id | Source | From | Where | Kind | Status | Commit | Comment |") table = 1
	}
	END { if (!added) append() }
' "$DOC" > "$WORK/out"
mv "$WORK/out" "$DOC"
cat "$WORK/rows"
