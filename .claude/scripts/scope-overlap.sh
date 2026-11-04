#!/bin/sh
set -eu

[ $# -ge 3 ] || { echo "usage: scope-overlap.sh <project-dir> <task-or-folder> <task-or-folder> [...]" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$1
shift

# plan-files.sh promises nothing about what a path may contain, so nothing here
# splits on whitespace or a delimiter, and every comparison is whole-line.
TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT HUP INT TERM

i=0
for arg in "$@"; do
	i=$((i + 1))
	case $arg in
	*/*)
		task=${arg##*/}
		proj=${arg%/knowledge-base/tasks/"$task"}
		if [ -z "$task" ] || [ "$proj" = "$arg" ]; then
			echo "not a task folder ending in /knowledge-base/tasks/<task>: $arg" >&2
			exit 2
		fi
		[ -n "$proj" ] || proj=/
		;;
	*)
		task=$arg
		proj=$PROJECT
		;;
	esac
	printf '%s' "$task" > "$TMPD/$i.name"
	sh "$SCRIPTS/plan-files.sh" "$proj" "$task" > "$TMPD/$i.raw" || exit 2
	grep -v '^$' "$TMPD/$i.raw" | sort -u > "$TMPD/$i.files"
done

cat "$TMPD"/*.files | sort | uniq -d > "$TMPD/shared"

# Not a pipeline, so the accumulation survives the loop.
overlap=""
while IFS= read -r f; do
	[ -n "$f" ] || continue
	owners=""
	j=0
	for arg in "$@"; do
		j=$((j + 1))
		if grep -Fxq -- "$f" "$TMPD/$j.files"; then
			owners="$owners $(cat "$TMPD/$j.name")"
		fi
	done
	overlap="$overlap$f:$owners
"
done < "$TMPD/shared"

[ -z "$overlap" ] && exit 0

printf '%s' "$overlap"
exit 1
