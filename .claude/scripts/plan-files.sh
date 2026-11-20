#!/bin/sh
# Paths are printed the way git prints them, so every consumer compares one spelling.
set -eu

usage="usage: plan-files.sh <project-dir> <task-name> [<plan file in the task folder>]"
[ $# -eq 2 ] || [ $# -eq 3 ] || { echo "$usage" >&2; exit 2; }
NAME=${3:-plan.md}
case "$NAME" in
'' | */* | .*) echo "$usage" >&2; exit 2 ;;
esac

PROJECT=$(CDPATH= cd -- "$1" && pwd)
PLAN="$PROJECT/knowledge-base/tasks/$2/$NAME"

if [ ! -f "$PLAN" ]; then
	echo "✗ no $NAME for task: $2" >&2
	exit 1
fi

if ! grep -q 'scope:begin' "$PLAN" || ! grep -q 'scope:end' "$PLAN"; then
	echo "✗ $NAME has no scope markers. Re-run /baozi-plan" >&2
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
