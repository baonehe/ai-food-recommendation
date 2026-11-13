#!/bin/sh
set -eu

NEW_KEY=baozi.base OLD_KEY=baoos.base
SET=""
START=0
case "${1:-}" in
--set)
	[ $# -eq 3 ] || { echo "usage: base-ref.sh --set <project-dir> <branch>" >&2; exit 2; }
	SET=$3
	set -- "$2"
	;;
--start)
	[ $# -eq 3 ] || { echo "usage: base-ref.sh --start <project-dir> <task-name>" >&2; exit 2; }
	START=1
	shift
	;;
esac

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
		echo "✗ $PROJECT shares core.bare or core.worktree across its worktrees, so baozi.base cannot be set for this worktree alone." >&2
		echo "  Move that setting into the main worktree first, as \"git help worktree\" describes under CONFIGURATION FILE." >&2
		exit 2
	fi
	[ "$(git config --bool extensions.worktreeConfig 2>/dev/null)" = true ] ||
		git config extensions.worktreeConfig true
	git config --worktree "$NEW_KEY" "$SET"
	git config --worktree --unset-all "$OLD_KEY" 2>/dev/null || true
fi

blocked() {
	echo "✗ No base ref found." >&2
	echo >&2
	printf '%s\n' "$1" >&2
	echo >&2
	echo "Why this matters: without a base, a diff shows only uncommitted work," >&2
	echo "and the work already committed on this branch goes unreviewed." >&2
	echo >&2
	echo "Name the branch this work started from. Take it from Base under Answered up front in the task's plan.md:" >&2
	echo >&2
	echo "  sh .claude/scripts/base-ref.sh --set . <branch>" >&2
	echo >&2
	echo "Then run the command that stopped here again." >&2
	echo "If that branch no longer exists, run /baozi-plan to choose the base again." >&2
	exit 3
}

if ! head=$(git rev-parse --verify --quiet HEAD); then
	if [ "$START" = 1 ]; then
		echo "⚠ HEAD has no commits yet, so the task has no start commit" >&2
		exit 1
	fi
	blocked "HEAD has no commits yet, so there is nothing to diff against."
fi

recorded=""
start=""
PROGRESS="$PROJECT/knowledge-base/tasks/$TASK/progress.md"
if [ -n "$TASK" ] && [ -f "$PROGRESS" ]; then
	recorded=$(sed -n 's/.*Started at `\([0-9a-f]\{7,40\}\)`.*/\1/p' "$PROGRESS" | head -n 1)
	if [ -n "$recorded" ]; then
		start=$(git rev-parse --verify --quiet "$recorded^{commit}" 2>/dev/null) || start=""
	fi
	if [ -n "$start" ] && ! git merge-base --is-ancestor "$start" HEAD 2>/dev/null; then
		start=""
	fi
fi

base=""
ref=""
why=""
key=$NEW_KEY
[ -n "$(git config "$NEW_KEY" 2>/dev/null || true)" ] || key=$OLD_KEY
configured=$(git config "$key" 2>/dev/null || true)
if [ -n "$configured" ]; then
	if ! git rev-parse --verify --quiet "$configured" >/dev/null 2>&1; then
		why="$key names $configured, which does not exist."
	elif base=$(git merge-base HEAD "$configured" 2>/dev/null); then
		ref=$configured
	else
		base=""
		why="$key names $configured, which shares no history with HEAD."
	fi
else
	contains=""
	for candidate_ref in origin/HEAD origin/main origin/master main master; do
		git rev-parse --verify --quiet "$candidate_ref" >/dev/null 2>&1 || continue
		candidate=$(git merge-base HEAD "$candidate_ref" 2>/dev/null) || continue
		if [ "$candidate" = "$head" ]; then
			[ -n "$contains" ] || contains=$candidate_ref
			continue
		fi
		base=$candidate
		ref=$candidate_ref
		break
	done
	if [ -z "$base" ] && [ -n "$contains" ]; then
		base=$head
		ref=$contains
	fi
	[ -n "$base" ] ||
		why="No ref among origin/HEAD, origin/main, origin/master, main, and master exists and shares history with HEAD."
fi

if [ "$START" = 1 ]; then
	if [ -z "$recorded" ]; then
		echo "⚠ progress.md records no start commit" >&2
		exit 1
	fi
	forked=""
	[ -z "$base" ] || [ "$base" = "$head" ] || forked=$base
	if [ -n "$start" ]; then
		if [ -n "$forked" ] && [ "$start" != "$forked" ] &&
			git merge-base --is-ancestor "$start" "$forked" 2>/dev/null; then
			echo "⚠ $ref moved past start commit $recorded, so the task starts at its fork point" >&2
			printf '%s\n' "$forked"
		else
			printf '%s\n' "$start"
		fi
		exit 0
	fi
	if [ -n "$forked" ]; then
		echo "⚠ start commit $recorded is not in HEAD's history, so the task starts at the fork point from $ref" >&2
		printf '%s\n' "$forked"
		exit 0
	fi
	echo "⚠ start commit $recorded is not in HEAD's history" >&2
	exit 1
fi

[ -n "$base" ] || blocked "$why"

# A base equal to HEAD hides work already committed on this branch, so the
# start commit progress.md records wins when HEAD descends from it.
if [ "$base" = "$head" ]; then
	if [ -n "$start" ]; then
		printf '%s\ttask:%s\n' "$start" "$TASK"
		exit 0
	fi
	echo "⚠ The base, $ref, is HEAD itself, so work already committed on this branch is not in the diff." >&2
	echo "  Pass the task name, or name the branch this work started from: sh .claude/scripts/base-ref.sh --set . <branch>" >&2
fi
printf '%s\t%s\n' "$base" "$ref"
