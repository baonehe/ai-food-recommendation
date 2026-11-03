#!/bin/sh
set -eu

MAX=10
ZERO=0000000000000000000000000000000000000000

usage() {
	echo "usage: why-trail.sh <project-dir> <file> [<start> [<end>]]" >&2
	exit 2
}

number() {
	case "$1" in
	'' | *[!0-9]*) return 1 ;;
	esac
}

[ $# -ge 2 ] && [ $# -le 4 ] || usage
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || { echo "✗ no such directory: $1" >&2; exit 2; }
FILE=$2
cd "$PROJECT"

git ls-files --error-unmatch -- "$FILE" >/dev/null 2>&1 || { echo "✗ not tracked by git: $FILE" >&2; exit 1; }
LINES=$(awk 'END { print NR }' "$FILE" 2>/dev/null) || { echo "✗ cannot read $FILE" >&2; exit 1; }
[ "$LINES" -gt 0 ] || { echo "✗ $FILE has no lines" >&2; exit 1; }

START=${3:-1}
END=${4:-${3:-$LINES}}
number "$START" && number "$END" || usage
if [ "$START" -lt 1 ] || [ "$START" -gt "$END" ] || [ "$END" -gt "$LINES" ]; then
	echo "✗ lines $START-$END are outside $FILE, which has $LINES" >&2
	exit 2
fi

IGNORE=
[ -f .git-blame-ignore-revs ] && IGNORE=.git-blame-ignore-revs
IGNORED=
[ -z "$IGNORE" ] || IGNORED=$(sed 's/#.*//' "$IGNORE" | awk 'NF { print $1 }')

BLAME=$(git blame -w -M -C --porcelain ${IGNORE:+--ignore-revs-file=$IGNORE} -L "$START,$END" -- "$FILE")
HEADERS=$(printf '%s\n' "$BLAME" | grep -E '^[0-9a-f]{40} [0-9]+ [0-9]+' | cut -d' ' -f1 || true)
UNCOMMITTED=$(printf '%s\n' "$HEADERS" | grep -c "^$ZERO\$" || true)
LOGGED=$(git log -L "$START,$END:$FILE" -s --format=%H HEAD 2>/dev/null || true)

SHAS=$(printf '%s\n%s\n' "$HEADERS" "$LOGGED" | grep -E '^[0-9a-f]{40}$' | grep -vx "$ZERO" | awk '!seen[$0]++' || true)
[ -z "$IGNORED" ] || SHAS=$(printf '%s\n' "$SHAS" | grep -vxF "$IGNORED" || true)

PREFIX=$(sh "$SCRIPTS/plane-config.sh" "$PROJECT" project)
case "$PREFIX" in
*[!A-Za-z0-9_]*) PREFIX= ;;
esac

TAB=$(printf '\t')
if [ -n "$SHAS" ]; then
	# git log -n turns --no-walk off and lists the parents, so head cuts the list.
	printf '%s\n' "$SHAS" | git log --no-walk=sorted --stdin --date=short --format="%h$TAB%ad$TAB%s" |
		head -n "$MAX" |
		while IFS=$TAB read -r sha date subject; do
			printf 'commit\t%s\t%s\t%s\n' "$sha" "$date" "$subject"
			git diff-tree --root -r --name-only --no-commit-id --relative "$sha" |
				sed -n 's|^knowledge-base/tasks/\([^/]*\)/.*|\1|p' | awk '!seen[$0]++' |
				while read -r task; do printf 'task\t%s\t%s\n' "$sha" "$task"; done
			[ -z "$PREFIX" ] ||
				git log -1 --format=%B "$sha" | grep -oEw "$PREFIX-[0-9]+" | awk '!seen[$0]++' |
				while read -r id; do printf 'ref\t%s\t%s\n' "$sha" "$id"; done
		done
fi

sed -n "${START},${END}p" "$FILE" | grep -oE 'knowledge-base/decisions/[A-Za-z0-9._/-]+\.md' | awk '!seen[$0]++' |
	while read -r path; do printf 'decision\t%s\n' "$path"; done

[ "$UNCOMMITTED" -eq 0 ] || printf 'uncommitted\t%s\n' "$UNCOMMITTED"
if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
	echo shallow
fi
