#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: learn-gate.sh <project-dir> <task-name>" >&2; exit 2; }

PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK="$PROJECT/knowledge-base/tasks/$2"

if [ ! -d "$TASK" ]; then
	echo "✗ /b-learn cannot run." >&2
	echo >&2
	echo "No such task: $2" >&2
	exit 2
fi

if [ ! -f "$TASK/summary.md" ]; then
	echo "✗ /b-learn cannot run." >&2
	echo >&2
	echo "This task has no summary.md." >&2
	echo >&2
	echo "Why this is blocked: a lesson drawn from work that never shipped is" >&2
	echo "a lesson about a guess." >&2
	echo >&2
	echo "  → /b-ship" >&2
	exit 1
fi

if ! out=$(sh "$(dirname -- "$0")/summary-check.sh" "$PROJECT" "$2" 2>&1); then
	echo "✗ /b-learn cannot run." >&2
	echo >&2
	printf '%s\n' "$out" >&2
	exit 1
fi

exit 0
