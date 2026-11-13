#!/bin/sh
set -eu

case $# in
1|2) ;;
*) echo "usage: diff-scope.sh <project-dir> [<task-name>]" >&2; exit 2 ;;
esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
cd "$PROJECT"

PAGES=$(sh "$SCRIPTS/pages-config.sh" "$PROJECT" dir 2>/dev/null) || PAGES=''
PAGES=${PAGES%/}

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
	echo "✗ not a git repository: $PROJECT" >&2
	exit 1
}

# The caller must hear that committed work is missing, or it reads a short
# list as the whole change.
rc=0
ref_line=$(sh "$SCRIPTS/base-ref.sh" "$PROJECT" ${2:+"$2"}) || rc=$?
case $rc in
0) base=$(printf '%s' "$ref_line" | cut -f1) ;;
3)
	base=""
	echo >&2
	echo "→ diff-scope.sh lists uncommitted paths only." >&2
	;;
*) exit "$rc" ;;
esac

{
	[ -n "$base" ] && git -c core.quotePath=false diff --name-only "$base"..HEAD
	# core.quotePath=false: git otherwise octal-escapes non-ASCII bytes into paths
	# that exist nowhere on disk. Only R and C lines lose their " -> " prefix.
	git -c core.quotePath=false status --porcelain -uall | awk '
		{
			status = substr($0, 1, 2)
			path = substr($0, 4)
			if (status ~ /[RC]/) {
				idx = index(path, " -> ")
				if (idx > 0) path = substr(path, idx + 4)
			}
			sub(/^"/, "", path)
			sub(/"$/, "", path)
			print path
		}
	'
} | grep -v '^knowledge-base/' | grep -v '^$' | sh "$SCRIPTS/baozi-paths.sh" "$PROJECT" |
	awk -v skip="${PAGES:+$PAGES/review/}" 'skip == "" || index($0, skip) != 1' | LC_ALL=C sort -u

exit "$rc"
