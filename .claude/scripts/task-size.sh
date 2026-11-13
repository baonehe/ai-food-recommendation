#!/bin/sh
# No gate is relaxed for a small tier: a review that skipped a domain its own
# triggers chose would skip the questions written for that exact file.
set -eu

[ $# -eq 2 ] || { echo "usage: task-size.sh <project-dir> <task-name>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)

declared=$(sh "$CLAUDE_DIR/scripts/plan-files.sh" "$PROJECT" "$2")
count=$(printf '%s' "$declared" | grep -c '' || true)

risky=$(sh "$CLAUDE_DIR/scripts/skill-select.sh" --plan "$PROJECT" "$2" 2>/dev/null |
	grep -xFf "$CLAUDE_DIR/scripts/risky-domains.txt" | tr '\n' ' ' | sed 's/ $//') || risky=''

if [ "$count" -gt 3 ]; then
	tier=standard
elif [ -n "$risky" ]; then
	tier=standard
elif [ "$count" -gt 1 ]; then
	tier=small
else
	tier=trivial
fi

paths="$count paths"
[ "$count" -eq 1 ] && paths="1 path"
if [ -n "$risky" ]; then
	printf '%s\t%s in scope, touching %s\n' "$tier" "$paths" "$(printf '%s' "$risky" | sed 's/ /, /g')"
else
	printf '%s\t%s in scope\n' "$tier" "$paths"
fi
