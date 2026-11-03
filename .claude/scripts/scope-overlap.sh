#!/bin/sh
set -eu

[ $# -ge 3 ] || { echo "usage: scope-overlap.sh <project-dir> <task1> <task2> [...]" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$1
shift

# plan-files.sh promises nothing about what a path may contain, so nothing here
# splits on whitespace or a delimiter, and every comparison is whole-line.
TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT HUP INT TERM

i=0
for task in "$@"; do
	i=$((i + 1))
	sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$task" > "$TMPD/$i.raw" || exit 2
	grep -v '^$' "$TMPD/$i.raw" | sort -u > "$TMPD/$i.files"
done

cat "$TMPD"/*.files | sort | uniq -d > "$TMPD/shared"

# Not a pipeline, so the accumulation survives the loop.
overlap=""
while IFS= read -r f; do
	[ -n "$f" ] || continue
	owners=""
	j=0
	for task in "$@"; do
		j=$((j + 1))
		if grep -Fxq -- "$f" "$TMPD/$j.files"; then
			owners="$owners $task"
		fi
	done
	overlap="$overlap$f:$owners
"
done < "$TMPD/shared"

[ -z "$overlap" ] && exit 0

printf '%s' "$overlap"
exit 1
