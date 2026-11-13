#!/bin/sh
# usage: upgrade-commits.sh <project-dir> [<base-ref>]
#
# Lists the commits between the base and HEAD that are Baozi upgrade commits,
# oldest first, one per line as "<sha><TAB><commit it installed>". An upgrade
# commit changes .claude/.baozi-commit and no path outside .claude/, and the
# installed commit is the content of that file in the commit. A merge commit is
# never an upgrade commit. The base is <base-ref> when given, otherwise the
# commit base-ref.sh prints for the project. Prints nothing and exits 0 when no
# commit matches. Exits 2 on bad arguments or a base that does not resolve, and
# 3 with base-ref.sh's own message when the project has no base ref.
set -eu

case $# in
1|2) ;;
*) echo "usage: upgrade-commits.sh <project-dir> [<base-ref>]" >&2; exit 2 ;;
esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
[ -d "$1" ] || { echo "✗ $1 is not a directory" >&2; exit 2; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
cd "$PROJECT"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
	echo "✗ not a git repository: $PROJECT" >&2
	exit 2
}

if [ $# -eq 2 ]; then
	git rev-parse --verify --quiet "$2^{commit}" >/dev/null 2>&1 || {
		echo "✗ $2 does not resolve to a branch or commit in $PROJECT" >&2
		exit 2
	}
	base=$2
else
	rc=0
	ref_line=$(sh "$SCRIPTS/base-ref.sh" "$PROJECT") || rc=$?
	[ "$rc" -eq 0 ] || exit "$rc"
	base=$(printf '%s' "$ref_line" | cut -f1)
fi

for sha in $(git rev-list --no-merges --reverse "$base..HEAD"); do
	paths=$(git -c core.quotePath=false diff-tree --root --no-renames -r --no-commit-id --name-only "$sha")
	[ -n "$paths" ] || continue
	printf '%s\n' "$paths" | grep -qxF '.claude/.baozi-commit' || continue
	printf '%s\n' "$paths" | grep -qv '^\.claude/' && continue
	installed=$(git show "$sha:.claude/.baozi-commit" 2>/dev/null) || continue
	printf '%s\t%s\n' "$sha" "$installed"
done
exit 0
