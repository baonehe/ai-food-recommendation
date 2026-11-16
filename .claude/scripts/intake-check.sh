#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: intake-check.sh <project-dir> <identifier>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
ID=$2

# The identifier is matched as a fixed whole line below, so a shape check here
# keeps a stray space or regex character from reaching grep.
if ! printf '%s\n' "$ID" | grep -Eq '^[A-Z][A-Z0-9]*-[0-9]+$'; then
	echo "intake-check.sh: '$ID' is not a Plane identifier such as AIPER-12" >&2
	exit 2
fi

PLANE=$(sh "$CLAUDE_DIR/scripts/plane-config.sh" "$PROJECT" project)
if [ -z "$PLANE" ]; then
	echo "intake-check.sh: no Plane project is set. Set plane-project in .claude/switches.yml" >&2
	exit 2
fi
if [ "${ID%-*}" != "$PLANE" ]; then
	echo "intake-check.sh: '$ID' is not in the Plane project $PLANE" >&2
	exit 2
fi

TASKS="$PROJECT/knowledge-base/tasks"
[ -d "$TASKS" ] || exit 1

found=1
for dir in "$TASKS"/*/; do
	[ -f "${dir}requirement.md" ] || continue
	if grep -Fxq "Source: $ID" "${dir}requirement.md"; then
		basename "$dir"
		found=0
	fi
done
exit "$found"
