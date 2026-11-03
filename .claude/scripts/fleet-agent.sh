#!/bin/sh
set -eu

[ $# -eq 3 ] || { echo "usage: fleet-agent.sh <project-dir> <role> <kind|writes>" >&2; exit 2; }

PROJECT=$(CDPATH= cd -- "$1" && pwd)
ROLE=$2
FIELD=$3

case "$FIELD" in
kind | writes) ;;
*) echo "usage: fleet-agent.sh <project-dir> <role> <kind|writes>" >&2; exit 2 ;;
esac

FILE="$PROJECT/.claude/agents/$ROLE.md"

if [ ! -f "$FILE" ]; then
	[ "$FIELD" = "kind" ] && echo claude
	exit 0
fi

if [ "$FIELD" = "kind" ]; then
	value=$(grep '^kind:' "$FILE" | head -n 1 | sed 's/^kind:[[:space:]]*//')
	[ -n "$value" ] && printf '%s\n' "$value" || echo claude
	exit 0
fi

raw=$(grep '^[[:space:]]*writes:' "$FILE" | head -n 1 | sed 's/^[[:space:]]*writes:[[:space:]]*//')

[ -n "$raw" ] || exit 0

case "$raw" in
\[*\])
	printf '%s' "$raw" | sed 's/^\[//; s/\]$//' | tr ',' '\n' |
		sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/^"//; s/"$//'
	;;
*)
	printf '%s\n' "$raw"
	;;
esac
