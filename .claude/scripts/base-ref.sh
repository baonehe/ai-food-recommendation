#!/bin/sh
set -eu

SET=""
if [ "${1:-}" = "--set" ]; then
	[ $# -eq 3 ] || { echo "usage: base-ref.sh --set <project-dir> <branch>" >&2; exit 2; }
	SET=$3
	set -- "$2"
fi

case $# in
1|2) ;;
*) echo "usage: base-ref.sh <project-dir> [<task-name>]" >&2; exit 2 ;;
esac

TASK=${2:-}
case "$TASK" in
*/*|*..*) echo "✗ task name must not contain '/' or '..': $TASK" >&2; exit 2 ;;
esac

PROJECT=$(CDPATH= cd -- "$1" && pwd)
cd "$PROJECT"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
	echo "✗ not a git repository: $PROJECT" >&2
	exit 1
}

if [ -n "$SET" ]; then
	git rev-parse --verify --quiet "$SET^{commit}" >/dev/null 2>&1 || {
		echo "✗ $SET does not resolve to a branch or commit in $PROJECT." >&2
		exit 2
	}
	# Git reads core.bare from the shared config in every worktree once
	# per-worktree config is on, so a bare repository's worktrees stop working.
	common=$(git rev-parse --git-common-dir)/config
	if [ "$(git config --file "$common" --bool core.bare 2>/dev/null)" = true ] ||
		git config --file "$common" core.worktree >/dev/null 2>&1; then
		echo "✗ $PROJECT shares core.bare or core.worktree across its worktrees, so baoos.base cannot be set for this worktree alone." >&2
		echo "  Move that setting into the main worktree first, as \"git help worktree\" describes under CONFIGURATION FILE." >&2
		exit 2
	fi
	[ "$(git config --bool extensions.worktreeConfig 2>/dev/null)" = true ] ||
		git config extensions.worktreeConfig true
	git config --worktree baoos.base "$SET"
fi

blocked() {
	echo "✗ No base ref found." >&2
	echo >&2
	printf '%s\n' "$1" >&2
	echo >&2
	echo "Why this matters: without a base, a diff shows only uncommitted work," >&2
	echo "and the work already committed on this branch goes unreviewed." >&2
	echo >&2
	echo "Name the branch this work started from:" >&2
	echo >&2
	echo "  sh .claude/scripts/base-ref.sh --set . <branch>" >&2
	exit 3
}

head=$(git rev-parse --verify --quiet HEAD) ||
	blocked "HEAD has no commits yet, so there is nothing to diff against."

# A base equal to HEAD hides work already committed on this branch, so the
# start commit progress.md records wins when HEAD descends from it.
start=""
PROGRESS="$PROJECT/knowledge-base/tasks/$TASK/progress.md"
if [ -n "$TASK" ] && [ -f "$PROGRESS" ]; then
	start=$(sed -n 's/.*Started at `\([0-9a-f]\{7,40\}\)`.*/\1/p' "$PROGRESS" | head -n 1)
	if [ -n "$start" ]; then
		start=$(git rev-parse --verify --quiet "$start^{commit}" 2>/dev/null) || start=""
	fi
	if [ -n "$start" ] && ! git merge-base --is-ancestor "$start" HEAD 2>/dev/null; then
		start=""
	fi
fi

found() {
	if [ "$1" = "$head" ]; then
		if [ -n "$start" ]; then
			printf '%s\ttask:%s\n' "$start" "$TASK"
			exit 0
		fi
		echo "⚠ The base, $2, is HEAD itself, so work already committed on this branch is not in the diff." >&2
		echo "  Pass the task name, or name the branch this work started from: sh .claude/scripts/base-ref.sh --set . <branch>" >&2
	fi
	printf '%s\t%s\n' "$1" "$2"
	exit 0
}

configured=$(git config baoos.base 2>/dev/null || true)
if [ -n "$configured" ]; then
	git rev-parse --verify --quiet "$configured" >/dev/null 2>&1 ||
		blocked "baoos.base names $configured, which does not exist."
	base=$(git merge-base HEAD "$configured" 2>/dev/null) ||
		blocked "baoos.base names $configured, which shares no history with HEAD."
	found "$base" "$configured"
fi

contains=""
for ref in origin/HEAD origin/main origin/master main master; do
	git rev-parse --verify --quiet "$ref" >/dev/null 2>&1 || continue
	candidate=$(git merge-base HEAD "$ref" 2>/dev/null) || continue
	if [ "$candidate" = "$head" ]; then
		[ -n "$contains" ] || contains=$ref
		continue
	fi
	found "$candidate" "$ref"
done

[ -z "$contains" ] || found "$head" "$contains"

blocked "No ref among origin/HEAD, origin/main, origin/master, main, and master exists and shares history with HEAD."
