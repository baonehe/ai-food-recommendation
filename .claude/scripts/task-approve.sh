#!/bin/sh
set -eu

usage() {
	echo 'usage: task-approve.sh [--by trusted|continuous|flow] requirement|plan|both <project-dir> <task-name>...' >&2
	exit 2
}

BY=''
if [ "${1:-}" = --by ]; then
	[ $# -ge 2 ] || usage
	case "$2" in trusted | continuous | flow) BY=$2 ;; *) usage ;; esac
	shift 2
fi
[ $# -ge 3 ] || usage
MODE=$1
case "$MODE" in
requirement) [ -z "$BY" ] || usage; DOCS=requirement ;;
plan) DOCS=plan ;;
both) DOCS='requirement plan' ;;
*) usage ;;
esac
PROJECT=$2
shift 2
case "$PROJECT" in *'
'*) usage ;; esac
for task in "$@"; do
	case "$task" in '' | -* | */* | *..* | *'
'*) usage ;; esac
done
if [ ! -d "$PROJECT" ]; then
	echo "✗ no project directory: $PROJECT" >&2
	exit 1
fi
PROJECT=$(CDPATH= cd -- "$PROJECT" && pwd)
CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PARSE="$CLAUDE_DIR/scripts/doc-parse.awk"

for doc in $DOCS; do
	for task in "$@"; do
		file="$PROJECT/knowledge-base/tasks/$task/$doc.md"
		if [ ! -f "$file" ]; then
			echo "✗ $file: status (missing), expected [!NOTE] Draft" >&2
			exit 1
		fi
		status=$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$task" "$doc")
		if [ "$status" != Draft ]; then
			echo "✗ $file: status ${status:-(none)}, expected [!NOTE] Draft" >&2
			exit 1
		fi
	done
done

WORK=$(mktemp -d)
printf '%s\n' "$@" > "$WORK/tasks"
TOUCHED=0
DONE=0
TEMP=''
cleanup() {
	result=$?
	trap - EXIT HUP INT TERM
	set +e
	if [ "$DONE" -eq 0 ]; then
		while IFS= read -r task; do
			steps="$PROJECT/knowledge-base/tasks/$task/steps.yml"
			if [ -f "$WORK/steps.$task" ]; then
				cp -p "$WORK/steps.$task" "$steps"
			elif [ -f "$WORK/nosteps.$task" ]; then
				rm -f "$steps"
			fi
		done < "$WORK/tasks"
		i=1
		while [ "$i" -le "$TOUCHED" ]; do
			file=$(cat "$WORK/$i.path")
			restore=$(mktemp "$file.XXXXXX")
			if ! cp -p "$WORK/$i" "$restore" || ! mv "$restore" "$file"; then
				echo "✗ could not restore $file" >&2
				result=1
			fi
			i=$((i + 1))
		done
	fi
	[ -z "$TEMP" ] || rm -f "$TEMP"
	rm -rf "$WORK"
	exit "$result"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
: > "$WORK/files"
n=0
for doc in $DOCS; do
	for task in "$@"; do
		file="$PROJECT/knowledge-base/tasks/$task/$doc.md"
		grep -qxF "$file" "$WORK/files" && continue
		n=$((n + 1))
		cp -p "$file" "$WORK/$n"
		printf '%s\n' "$file" > "$WORK/$n.path"
		printf '%s\n' "$file" >> "$WORK/files"
	done
done

for task in "$@"; do
	steps="$PROJECT/knowledge-base/tasks/$task/steps.yml"
	if [ -f "$steps" ]; then cp -p "$steps" "$WORK/steps.$task"; else : > "$WORK/nosteps.$task"; fi
done

TODAY=$(date +%F)
while IFS= read -r file; do
	sum=''
	case "$file" in
	*/requirement.md) status='[!SUCCESS] Agreed' ;;
	*/plan.md)
		status='[!SUCCESS] Approved'
		recorded=$(awk -v part=field -v name=Requirement -f "$PARSE" "$file")
		if [ "$recorded" = '{{REQUIREMENT}}' ]; then
			task=${file%/plan.md}
			task=${task##*/}
			sum=$(sh "$CLAUDE_DIR/scripts/plan-gate.sh" --requirement-sum "$PROJECT" "$task")
		fi
		;;
	esac
	TEMP=$(mktemp "$file.XXXXXX")
	cp -p "$file" "$TEMP"
	TA_STATUS=$status TA_DATE=$TODAY TA_SUM=$sum TA_BY=$BY awk '
		BEGIN {
			status = ENVIRON["TA_STATUS"]; today = ENVIRON["TA_DATE"]
			sum = ENVIRON["TA_SUM"]; by = ENVIRON["TA_BY"]
		}
		!h1 { print; if (/^#[ \t]/) h1 = 1; next }
		!header && /^[ \t]*$/ { print; next }
		!header { header = 1; print "> " status; next }
		!ended && /^>/ {
			line = $0
			sub(/Updated `[^`]*`/, "Updated `" today "`", line)
			if (sum != "") sub(/Requirement `\{\{REQUIREMENT\}\}`/, "Requirement `" sum "`", line)
			if (by != "" && status == "[!SUCCESS] Approved") {
				gsub(/ · Approved by `[^`]*`/, "", line)
				if (line ~ /^> Approved by `[^`]*`[ \t]*$/) next
				sub(/Approved by `[^`]*` · /, "", line)
				sub(/Requirement `[^`]*`/, "& · Approved by `" by "`", line)
			}
			print line
			next
		}
		{ ended = 1; print }
	' "$file" > "$TEMP"
	TOUCHED=$((TOUCHED + 1))
	mv "$TEMP" "$file"
	TEMP=''
done < "$WORK/files"

for doc in $DOCS; do
	case "$doc" in requirement) word=Agreed ;; plan) word=Approved ;; esac
	for task in "$@"; do
		sh "$CLAUDE_DIR/scripts/task-step.sh" --set "$PROJECT" "$task" "$doc" "$word" || exit 1
	done
done

FAILED=0
: > "$WORK/gates"
for doc in $DOCS; do
	for task in "$@"; do
		if ! sh "$CLAUDE_DIR/scripts/$doc-gate.sh" "$PROJECT" "$task" >> "$WORK/gates" 2>&1; then
			FAILED=1
		fi
	done
done
if [ "$FAILED" -eq 1 ]; then
	cat "$WORK/gates" >&2
	exit 1
fi
DONE=1
while IFS= read -r file; do
	printf 'Approved %s\n' "${file#"$PROJECT"/}"
done < "$WORK/files"
