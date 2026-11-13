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

PHYS=$(cd -P -- "$(git rev-parse --show-toplevel)" && pwd -P)
DIR=$(dirname -- "$PHYS")/$(basename -- "$PHYS")-base-$TASK

LEGACY_REL="baozi/base-$TASK" OLD_REL="baoos/base-$TASK"
LEGACY_DIR=$(git rev-parse --git-path "$LEGACY_REL")
case "$LEGACY_DIR" in
/*) ;;
*) LEGACY_DIR=$PROJECT/$LEGACY_DIR ;;
esac
OLD_DIR=$(git rev-parse --git-path "$OLD_REL")
case "$OLD_DIR" in
/*) ;;
*) OLD_DIR=$PROJECT/$OLD_DIR ;;
esac

if [ "$ACTION" = add ]; then
	REF=$4
	for taken in "$DIR" "$LEGACY_DIR" "$OLD_DIR"; do
		if [ -e "$taken" ]; then
			echo "✗ a base copy for $TASK already exists at $taken." >&2
			echo "  Remove it first: sh .claude/scripts/base-worktree.sh remove . $TASK" >&2
			exit 1
		fi
	done
	git rev-parse --verify --quiet "$REF^{commit}" >/dev/null 2>&1 || {
		echo "✗ $REF does not resolve to a commit in $PROJECT." >&2
		exit 1
	}
	git worktree add --quiet --detach "$DIR" "$REF" >/dev/null || {
		echo "✗ git worktree add failed for $DIR." >&2
		exit 1
	}
	printf '%s\n' "$DIR"
	exit 0
fi

REGISTERED=$(git worktree list --porcelain)
if printf '%s\n' "$REGISTERED" | grep -Fxq "worktree $DIR"; then
	if ! git worktree remove --force "$DIR" >/dev/null 2>&1; then
		rm -rf "$DIR"
		git worktree prune
	fi
elif [ -e "$DIR" ]; then
	echo "✗ $DIR exists and is not a base copy of $PROJECT. Remove it by hand if it is not needed." >&2
	exit 1
fi
[ ! -e "$DIR" ] || {
	echo "✗ could not remove $DIR." >&2
	exit 1
}

for gone in "$LEGACY_DIR" "$OLD_DIR"; do
	if [ -e "$gone" ]; then
		if ! git worktree remove --force "$gone" >/dev/null 2>&1; then
			rm -rf "$gone"
			git worktree prune
		fi
	fi
	[ ! -e "$gone" ] || {
		echo "✗ could not remove $gone." >&2
		exit 1
	}
done
