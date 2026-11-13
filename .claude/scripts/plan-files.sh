#!/bin/sh
# Paths are printed the way git prints them, so every consumer compares one spelling.
set -eu

[ $# -eq 2 ] || { echo "usage: plan-files.sh <project-dir> <task-name>" >&2; exit 2; }

PROJECT=$(CDPATH= cd -- "$1" && pwd)
PLAN="$PROJECT/knowledge-base/tasks/$2/plan.md"

if [ ! -f "$PLAN" ]; then
	echo "✗ no plan.md for task: $2" >&2
	exit 1
fi

if ! grep -q 'scope:begin' "$PLAN" || ! grep -q 'scope:end' "$PLAN"; then
	echo "✗ plan.md has no scope markers. Re-run /baozi-plan" >&2
	exit 2
fi

awk '
	/scope:end/ && inside { exit }
	/scope:begin/ && !inside { inside = 1; next }
	inside && /^[[:space:]]*-[[:space:]]+/ {
		sub(/^[[:space:]]*-[[:space:]]+/, "")
		sub(/[[:space:]]+$/, "")
		if ($0 ~ /^`[^`]+`$/) $0 = substr($0, 2, length($0) - 2)
		while (sub(/^\.\//, "")) {}
		if (length($0)) print
	}
' "$PLAN"
