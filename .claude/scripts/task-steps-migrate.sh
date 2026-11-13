#!/bin/sh
set -u

# usage: task-steps-migrate.sh <project-dir> [<task-name>]
# Fills the <step>.status lines of steps.yml from the Document Status of each
# task's Markdown files, for tasks written before steps.yml held a status. It
# keeps every status line already there, so it is safe to run again. A task
# folder with no Markdown file of a step is left alone.

[ $# -ge 1 ] && [ $# -le 2 ] || { echo "usage: task-steps-migrate.sh <project-dir> [<task-name>]" >&2; exit 2; }
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$1
TASKS="$PROJECT/knowledge-base/tasks"
[ -d "$PROJECT" ] || { echo "No such directory: $PROJECT" >&2; exit 2; }

if [ $# -eq 2 ]; then
	[ -d "$TASKS/$2" ] || { echo "No such task: $2" >&2; exit 2; }
	sh "$SCRIPTS/task-step.sh" --migrate "$PROJECT" "$2"
	exit $?
fi

[ -d "$TASKS" ] || exit 0
rc=0
for dir in "$TASKS"/*/; do
	[ -d "$dir" ] || continue
	name=$(basename -- "$dir")
	sh "$SCRIPTS/task-step.sh" --migrate "$PROJECT" "$name" || { echo "✗ could not migrate $name" >&2; rc=1; }
done
exit $rc
