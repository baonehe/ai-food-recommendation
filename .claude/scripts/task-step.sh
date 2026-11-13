#!/bin/sh
set -u

# usage: task-step.sh <project-dir> <task-name> <step>
#        task-step.sh --status <project-dir> <task-name> <step>
#        task-step.sh --set <project-dir> <task-name> <step> <status>
#        task-step.sh --migrate <project-dir> <task-name>
#        task-step.sh --note <project-dir> <task-name> <step>
# knowledge-base/tasks/<task-name>/steps.yml is a flat file of
# <step>.<field>: <value> lines.
# Without a flag, exits 0 and prints the reason when the user marked the step
# skipped (<step>.skipped: yes) and gave <step>.reason. Exits 1 and prints
# nothing when the step is not skipped, or when steps.yml is missing.
# --status prints <step>.status, a Document Status word such as Agreed, Pass, or
# Merged, or nothing when the step has no status. A task with no <step>.status
# line, or an empty one, gets the word from the Document Status of its Markdown
# file.
# --set writes <step>.status and the Document Status line of the step's file,
# both or neither. It is the only writer of a status line. --migrate writes the
# statuses a task still lacks, from its Markdown files, and changes nothing
# else. --note prints one line when steps.yml and the step's file disagree.
# Exits 2 on bad arguments.

MODE=skip
case "${1:-}" in
--status) MODE=status; shift ;;
--set) MODE=set; shift ;;
--migrate) MODE=migrate; shift ;;
--note) MODE=note; shift ;;
esac

case "$MODE" in
skip | status | note) [ $# -eq 3 ] || { echo "usage: task-step.sh [--status] <project-dir> <task-name> <step>" >&2; exit 2; } ;;
set) [ $# -eq 4 ] || { echo "usage: task-step.sh --set <project-dir> <task-name> <step> <status>" >&2; exit 2; } ;;
migrate) [ $# -eq 2 ] || { echo "usage: task-step.sh --migrate <project-dir> <task-name>" >&2; exit 2; } ;;
esac
case "$2" in
'' | */* | *..* | -* | .*) echo "Invalid task name: $2" >&2; exit 2 ;;
esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DIR="$1/knowledge-base/tasks/$2"
FILE="$DIR/steps.yml"
STATUS_STEPS="requirement plan implement test review ship"

doc_of() {
	case "$1" in
	requirement) echo requirement.md ;;
	plan) echo plan.md ;;
	implement) echo progress.md ;;
	test) echo test-report.md ;;
	review) echo review.md ;;
	ship) echo summary.md ;;
	*) return 1 ;;
	esac
}

callout_of() {
	case "$1" in
	Draft | 'In progress' | Pending) echo NOTE ;;
	Agreed | Approved | Complete | Pass | Cleared | Merged) echo SUCCESS ;;
	'Findings open') echo WARNING ;;
	Fail) echo DANGER ;;
	Superseded | 'Not applicable' | Recorded) echo QUOTE ;;
	*) return 1 ;;
	esac
}

valid_status() {
	case "$1:$2" in
	requirement:Draft | requirement:Agreed) ;;
	plan:Draft | plan:Approved | plan:Superseded) ;;
	implement:'In progress' | implement:Complete) ;;
	test:Pending | test:Pass | test:Fail | test:'Not applicable') ;;
	review:Pending | review:'Findings open' | review:Cleared | review:'Not applicable') ;;
	ship:Draft | ship:Merged) ;;
	*) return 1 ;;
	esac
}

key_value() {
	[ -f "$FILE" ] || return 1
	awk -v key="$1" '
		index($0, key ":") == 1 {
			v = substr($0, length(key) + 2)
			sub(/\r$/, "", v)
			gsub(/^[ \t]+|[ \t]+$/, "", v)
			if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
			value = v
			found = 1
		}
		END { if (!found) exit 1; print value }
	' "$FILE" 2>/dev/null
}

derive() {
	_doc="$DIR/$(doc_of "$1")"
	[ -f "$_doc" ] || return 0
	awk -v part=status -f "$SCRIPTS/doc-parse.awk" "$_doc" | awk '
		match($0, /^\[![A-Za-z]+\] /) {
			type = substr($0, 3, RLENGTH - 4)
			word = substr($0, RLENGTH + 1)
			ok = 0
			if (type == "NOTE" && (word == "Draft" || word == "In progress" || word == "Pending")) ok = 1
			if (type == "SUCCESS" && (word == "Agreed" || word == "Approved" || word == "Complete" || word == "Pass" || word == "Cleared" || word == "Merged")) ok = 1
			if (type == "WARNING" && word == "Findings open") ok = 1
			if (type == "QUOTE" && (word == "Superseded" || word == "Not applicable" || word == "Recorded")) ok = 1
			if ((type == "DANGER" || type == "NOTE") && word ~ /^Fail/) ok = 1
			print ok ? word : $0
			next
		}
		{ print }
	'
}

status_of() {
	if _v=$(key_value "$1.status") && [ -n "$_v" ]; then
		printf '%s\n' "$_v"
	else
		derive "$1"
	fi
}

LOCK="$FILE.lock"
HELD=0

unlock() {
	[ "$HELD" = 1 ] || return 0
	rm -rf "$LOCK"
	HELD=0
}

lock() {
	_tries=0
	while ! mkdir "$LOCK" 2>/dev/null; do
		_owner=$(cat "$LOCK/pid" 2>/dev/null)
		if [ -n "$_owner" ] && ! kill -0 "$_owner" 2>/dev/null; then
			rm -rf "$LOCK"
			continue
		fi
		_tries=$((_tries + 1))
		if [ "$_tries" -gt 300 ]; then
			rm -rf "$LOCK"
			mkdir "$LOCK" 2>/dev/null && break
			echo "✗ could not lock $FILE" >&2
			return 1
		fi
		sleep 0.1 2>/dev/null || sleep 1
	done
	HELD=1
	trap unlock EXIT
	trap 'exit 1' HUP INT TERM
	printf '%s\n' "$$" > "$LOCK/pid"
}

put() {
	[ -f "$FILE" ] || : > "$FILE" || return 1
	_tmp=$(mktemp "$FILE.XXXXXX") || return 1
	cp -p "$FILE" "$_tmp" || { rm -f "$_tmp"; return 1; }
	PUT_KEY=$1 PUT_VALUE=$2 awk '
		BEGIN { key = ENVIRON["PUT_KEY"]; value = ENVIRON["PUT_VALUE"] }
		{ sub(/[[:space:]]+$/, "") }
		index($0, key ":") == 1 { if (!done) { print (value == "" ? key ":" : key ": " value); done = 1 } ; next }
		{ print }
		END { if (!done) print (value == "" ? key ":" : key ": " value) }
	' "$FILE" > "$_tmp" || { rm -f "$_tmp"; return 1; }
	mv "$_tmp" "$FILE" || { rm -f "$_tmp"; return 1; }
}

migrate() {
	_fresh=0
	if [ ! -f "$FILE" ]; then
		_any=0
		for _s in $STATUS_STEPS; do
			[ -f "$DIR/$(doc_of "$_s")" ] && _any=1
		done
		[ "$_any" = 1 ] || return 0
		cp "$SCRIPTS/../templates/task-lifecycle/steps.yml" "$FILE" || return 1
		_fresh=1
	fi
	for _s in $STATUS_STEPS; do
		_have=$(key_value "$_s.status")
		if [ "$_fresh" = 1 ] || [ -z "$_have" ]; then
			_word=$(derive "$_s")
			[ -z "$_word" ] || put "$_s.status" "$_word" || return 1
		fi
	done
}

case "$MODE" in
status)
	case " $STATUS_STEPS " in
	*" $3 "*) ;;
	*) echo "$3 has no status" >&2; exit 2 ;;
	esac
	status_of "$3"
	exit 0
	;;
migrate)
	[ -d "$DIR" ] || { echo "No task folder: $2" >&2; exit 1; }
	lock || exit 1
	migrate || { echo "✗ could not write $FILE" >&2; exit 1; }
	exit 0
	;;
note)
	case " $STATUS_STEPS " in
	*" $3 "*) ;;
	*) echo "$3 has no status" >&2; exit 2 ;;
	esac
	_yaml=$(key_value "$3.status")
	_doc_word=$(derive "$3")
	if [ -n "$_yaml" ] && [ -n "$_doc_word" ] && [ "$_yaml" != "$_doc_word" ]; then
		printf 'steps.yml says %s is %s, but %s says %s. Change a status with: sh .claude/scripts/task-step.sh --set . %s %s <status>\n' \
			"$3" "$_yaml" "$(doc_of "$3")" "$_doc_word" "$2" "$3"
	fi
	exit 0
	;;
set)
	STEP=$3
	NEW=$4
	doc_of "$STEP" >/dev/null 2>&1 || { echo "$STEP has no status" >&2; exit 2; }
	valid_status "$STEP" "$NEW" || { echo "$NEW is not a status of the $STEP step" >&2; exit 2; }
	[ -d "$DIR" ] || { echo "No task folder: $2" >&2; exit 1; }
	DOC="$DIR/$(doc_of "$STEP")"
	lock || exit 1
	_new=""
	if [ -f "$DOC" ]; then
		_new=$(mktemp "$DOC.XXXXXX") || exit 1
		if ! STATUS_LINE="> [!$(callout_of "$NEW")] $NEW" TODAY=$(date +%F) awk '
			BEGIN { line = ENVIRON["STATUS_LINE"]; today = ENVIRON["TODAY"] }
			{ cr = ($0 ~ /\r$/) ? "\r" : ""; bare = $0; sub(/\r$/, "", bare) }
			!h1 { print; if (bare ~ /^#[ \t]/) h1 = 1; next }
			!done && bare ~ /^[ \t]*$/ { print; next }
			!done {
				if (bare !~ /^> \[![A-Za-z]+\]/) exit 1
				print line cr
				done = 1
				header = 1
				next
			}
			header && bare !~ /^>/ { header = 0 }
			header { sub(/Updated `[^`]*`/, "Updated `" today "`") }
			{ print }
			END { if (!done) exit 1 }
		' "$DOC" > "$_new"; then
			rm -f "$_new"
			echo "✗ $(doc_of "$STEP") has no Document Status line under its H1, so $STEP stays as it was" >&2
			exit 1
		fi
	fi
	if ! migrate || ! put "$STEP.status" "$NEW"; then
		[ -z "$_new" ] || rm -f "$_new"
		echo "✗ could not write $FILE, so $STEP stays as it was" >&2
		exit 1
	fi
	if [ -n "$_new" ]; then
		cat "$_new" > "$DOC"
		rm -f "$_new"
	fi
	exit 0
	;;
esac

case "$3" in
'' | [!a-z]* | *[!a-z0-9-]*) echo "Invalid step name: $3" >&2; exit 2 ;;
esac
[ -f "$FILE" ] || exit 1

out=$(awk -v step="$3" '
	function value(line, key,    v) {
		v = substr(line, length(key) + 2)
		sub(/\r$/, "", v)
		gsub(/^[ \t]+|[ \t]+$/, "", v)
		if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
		return v
	}
	index($0, step ".skipped:") == 1 { skipped = tolower(value($0, step ".skipped")) }
	index($0, step ".reason:") == 1 { reason = value($0, step ".reason") }
	END {
		if (skipped != "yes" && skipped != "true") exit 1
		if (reason == "") exit 2
		print reason
	}
' "$FILE")
rc=$?
case $rc in
0) printf '%s\n' "$out" ;;
2) echo "$3 is marked skipped in steps.yml with no reason, so it does not count." >&2; exit 1 ;;
*) exit 1 ;;
esac
