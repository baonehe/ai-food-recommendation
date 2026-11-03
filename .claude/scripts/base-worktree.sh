#!/bin/sh
set -eu

usage() {
	echo "usage: base-worktree.sh add <project-dir> <task-name> <ref>" >&2
	echo "       base-worktree.sh remove <project-dir> <task-name>" >&2
	exit 2
}

ACTION=${1:-}
case "$ACTION" in
add) [ $# -eq 4 ] || usage ;;
remove) [ $# -eq 3 ] || usage ;;
*) usage ;;
esac

TASK=$3
case "$TASK" in
''|*/*|*..*) echo "✗ task name must not contain '/' or '..': $TASK" >&2; exit 2 ;;
esac

PROJECT=$(CDPATH= cd -- "$2" && pwd)
cd "$PROJECT"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
	echo "✗ not a git repository: $PROJECT" >&2
	exit 1
}

DIR=$(git rev-parse --git-path "baoos/base-$TASK")
case "$DIR" in
/*) ;;
*) DIR=$PROJECT/$DIR ;;
esac

if [ "$ACTION" = add ]; then
	REF=$4
	if [ -e "$DIR" ]; then
		echo "✗ a base copy for $TASK already exists at $DIR." >&2
		echo "  Remove it first: sh .claude/scripts/base-worktree.sh remove . $TASK" >&2
		exit 1
	fi
	git rev-parse --verify --quiet "$REF^{commit}" >/dev/null 2>&1 || {
		echo "✗ $REF does not resolve to a commit in $PROJECT." >&2
		exit 1
	}
	mkdir -p "$(dirname -- "$DIR")"
	git worktree add --quiet --detach "$DIR" "$REF" >/dev/null || {
		echo "✗ git worktree add failed for $DIR." >&2
		exit 1
	}
	printf '%s\n' "$DIR"
	exit 0
fi

if [ -e "$DIR" ]; then
	if ! git worktree remove --force "$DIR" >/dev/null 2>&1; then
		rm -rf "$DIR"
		git worktree prune
	fi
fi
[ ! -e "$DIR" ] || {
	echo "✗ could not remove $DIR." >&2
	exit 1
}
