#!/bin/sh
set -eu

[ $# -ge 1 ] || { echo "usage: writing-check.sh <file.md>..." >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES="$SCRIPTS/../rules/writing.md"

if [ ! -f "$RULES" ]; then
	echo "✗ cannot check: $RULES does not exist" >&2
	exit 2
fi

PHRASES="$SCRIPTS/writing-phrases.tsv"
[ -f "$PHRASES" ] || { echo "✗ cannot check: $PHRASES does not exist" >&2; exit 2; }

rc=0
for f in "$@"; do
	[ -f "$f" ] || continue
	# The rule file is guidance, so do not lint its examples.
	[ "$(CDPATH= cd -- "$(dirname -- "$f")" && pwd)/$(basename -- "$f")" = \
		"$(CDPATH= cd -- "$(dirname -- "$RULES")" && pwd)/writing.md" ] && continue
	out=$(awk -v pf="$PHRASES" -f "$SCRIPTS/fence.awk" -f "$SCRIPTS/writing-check.awk" \
		"$PHRASES" "$f")
	if [ -n "$out" ]; then
		printf '%s\n' "$out"
		rc=1
	fi
done
exit "$rc"
