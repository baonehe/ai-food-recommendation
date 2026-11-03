#!/bin/sh
set -eu

[ $# -ge 1 ] || { echo "usage: layout-check.sh <file.md>..." >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES="$SCRIPTS/../rules/markdown.md"

if [ ! -f "$RULES" ]; then
	echo "✗ cannot check: $RULES does not exist" >&2
	exit 2
fi

limits=$(awk '
	/^#+ / { inside = ($0 == "### Checked by layout-check.sh"); next }
	inside && /^\| L[0-9]+ \|/ {
		row = $0
		sub(/^\| /, "", row); sub(/ \|$/, "", row)
		n = split(row, cell, / \| /)
		if (cell[n] ~ /^[0-9]+$/) printf "-v %s=%s ", tolower(cell[1]), cell[n]
	}
' "$RULES")
for id in l1 l2 l3 l4 l5; do
	case " $limits" in
	*" -v $id="*) ;;
	*)
		echo "✗ cannot check: $RULES has no limit for $(printf '%s' "$id" | tr l L)" >&2
		exit 2
		;;
	esac
done

rc=0
for f in "$@"; do
	[ -f "$f" ] || continue
	# LC_ALL=C makes awk see bytes, so layout-check.awk can count characters
	# the same way under every awk.
	out=$(LC_ALL=C awk $limits -f "$SCRIPTS/fence.awk" -f "$SCRIPTS/layout-check.awk" "$f")
	if [ -n "$out" ]; then
		printf '%s\n' "$out"
		rc=1
	fi
done
exit "$rc"
