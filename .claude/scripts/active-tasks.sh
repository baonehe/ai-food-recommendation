#!/bin/sh
# usage: active-tasks.sh <project-dir>
#
# Prints the name of every task folder under knowledge-base/tasks/ that
# task-active.sh calls active, one per line, in folder order. It exits 0, or 2
# on a missing argument.
#
# One awk pass rules out the folders task-active.sh would call inactive by its
# first checks: no progress.md, an "On hold:" line in requirement.md, or a
# summary.md next to a ship status of Merged. The ship status is the last
# ship.status line of steps.yml, or with no such line or an empty one the Document
# Status of summary.md, as task-step.sh --status reads it. task-active.sh decides every
# other folder, so its step and feedback rules live in one place.
# tests/active_tasks_test.sh compares this script with task-active.sh on the
# same fixtures, so a change to either rule fails it.
set -u

[ $# -eq 1 ] || { echo "usage: active-tasks.sh <project-dir>" >&2; exit 2; }
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || exit 0
TASKS="$PROJECT/knowledge-base/tasks"
[ -d "$TASKS" ] || exit 0
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

NL='
'
candidates=''
for dir in "$TASKS"/*/; do
	[ -f "${dir}progress.md" ] || continue
	name=${dir%/}
	name=${name##*/}
	if [ -f "${dir}summary.md" ]; then
		candidates="$candidates$name	S$NL"
	else
		candidates="$candidates$name	-$NL"
	fi
done
[ -n "$candidates" ] || exit 0

printf '%s' "$candidates" | TASKS_DIR="$TASKS" awk -F '\t' '
	{
		name = $1
		has_summary = ($2 == "S")
		base = ENVIRON["TASKS_DIR"] "/" name "/"
		onhold = 0
		file = base "requirement.md"
		while ((getline line < file) > 0) {
			if (line ~ /^On hold:/) { onhold = 1; break }
		}
		close(file)
		if (onhold) next

		merged = 0
		if (has_summary) {
			explicit = 0
			status = ""
			file = base "steps.yml"
			while ((getline line < file) > 0) {
				if (index(line, "ship.status:") == 1) {
					v = substr(line, length("ship.status") + 2)
					sub(/\r$/, "", v)
					gsub(/^[ \t]+|[ \t]+$/, "", v)
					if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
					status = v
					explicit = (v != "")
				}
			}
			close(file)
			if (explicit) {
				merged = (status == "Merged")
			} else {
				h1 = 0
				file = base "summary.md"
				while ((getline line < file) > 0) {
					if (!h1) { if (line ~ /^#[ \t]/) h1 = 1; continue }
					if (line ~ /^[ \t]*$/) continue
					sub(/[ \t]+$/, "", line)
					if (line == "> [!SUCCESS] Merged") merged = 1
					break
				}
				close(file)
			}
		}
		if (!merged) print name
	}
' | while IFS= read -r name; do
	if sh "$SCRIPTS/task-active.sh" "$PROJECT" "$name" 2>/dev/null; then printf '%s\n' "$name"; fi
done
exit 0
