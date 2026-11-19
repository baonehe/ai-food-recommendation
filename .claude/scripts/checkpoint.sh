#!/bin/sh
# usage: checkpoint.sh commit <project-dir> <task-name> <role> [<note>]
#        checkpoint.sh squash <project-dir> <task-name>
#
# commit stages the paths plan-files.sh declares for the task, when they exist,
# plus the task folder, and commits only those paths with the subject
# "checkpoint(<task-name>): <role>[, <note>]". Other staged or changed paths are
# left alone. It commits nothing when those paths have no change, and refuses
# the default branch and a detached HEAD. When plan-files.sh fails, it refuses,
# because the source changes would stay uncommitted. Two cases commit the task
# folder only and say so: the plan step is marked skipped in steps.yml, and a
# baozi-librarian or baozi-planner step that runs before the task has a plan.md.
#
# A baozi-librarian step also commits each knowledge-base/ path that changed
# since the step's scope snapshot, which fleet-scope-check.sh takes. A path in
# another task's folder under knowledge-base/tasks/ stays out, and so does a
# path another session wrote. With no snapshot, no such path is added.
#
# squash undoes the task's checkpoints with a soft reset to the commit before the
# oldest one, so the work stays staged for the one commit /baozi-open-mr writes.
# It rewrites nothing older than the first checkpoint. It refuses, and changes
# nothing, when a commit that is not a checkpoint of this task sits after the
# first one, when a merge does, when the first one is a root commit, or when the
# branch's upstream already holds it.
#
# Exit 0 on success or nothing to do, 1 for a refusal, 2 for a bad argument.
set -eu

usage() {
	echo "usage: checkpoint.sh commit <project-dir> <task-name> <role> [<note>]" >&2
	echo "       checkpoint.sh squash <project-dir> <task-name>" >&2
	exit 2
}

MODE=${1:-}
case "$MODE" in
commit) [ $# -eq 4 ] || [ $# -eq 5 ] || usage ;;
squash) [ $# -eq 3 ] || usage ;;
*) usage ;;
esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
[ -d "$2" ] || { echo "✗ no such directory: $2" >&2; exit 2; }
PROJECT=$(CDPATH= cd -- "$2" && pwd)
TASK=$3
case "$TASK" in
'' | *[!A-Za-z0-9_-]*) echo "✗ not a valid task name: $TASK" >&2; exit 2 ;;
esac
NL='
'
PREFIX="checkpoint($TASK): "

cd "$PROJECT"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "✗ not a git repository: $PROJECT" >&2; exit 1; }

BRANCH=$(git symbolic-ref -q --short HEAD || true)

if [ "$MODE" = commit ]; then
	ROLE=$4
	NOTE=${5:-}
	case "$ROLE" in
	'' | *[!a-z-]*) echo "✗ not a valid role name: $ROLE" >&2; exit 2 ;;
	esac
	case "$NOTE" in
	*"$NL"*) echo "✗ the note must be one line" >&2; exit 2 ;;
	esac

	[ -n "$BRANCH" ] || { echo "✗ HEAD is detached, so no checkpoint is made" >&2; exit 1; }
	DEFAULT=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
	DEFAULT=${DEFAULT#origin/}
	for name in "$DEFAULT" main master; do
		if [ -n "$name" ] && [ "$BRANCH" = "$name" ]; then
			echo "✗ $BRANCH is the default branch, so no checkpoint is made. Never commit a task there" >&2
			exit 1
		fi
	done

	folder_only=''
	rc=0
	errfile=$(mktemp)
	declared=$(sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$TASK" 2>"$errfile") || rc=$?
	plan_err=$(cat "$errfile")
	rm -f "$errfile"
	if [ "$rc" -ne 0 ]; then
		declared=''
		if reason=$(sh "$SCRIPTS/task-step.sh" "$PROJECT" "$TASK" plan 2>/dev/null); then
			folder_only="the plan step is skipped ($reason), task folder only"
		elif [ "$rc" -eq 1 ] && { [ "$ROLE" = baozi-librarian ] || [ "$ROLE" = baozi-planner ]; }; then
			folder_only="$ROLE runs before the plan, task folder only"
		else
			echo "✗ no checkpoint is made for $ROLE: ${plan_err:-plan-files.sh exits $rc}" >&2
			echo "  A checkpoint without the plan's scope would leave the source changes uncommitted." >&2
			exit 1
		fi
	fi
	pages=''
	if [ "$ROLE" = baozi-librarian ]; then
		changed=$(sh "$SCRIPTS/fleet-scope-check.sh" changed "$PROJECT" "$TASK" 2>/dev/null) || changed=''
		foreign=$(printf '%s\n' "$changed" | sh "$SCRIPTS/session-paths.sh" outside "$PROJECT" "$TASK" 2>/dev/null) || foreign=''
		pages=$(PAGES_FOREIGN=$foreign awk '
			BEGIN {
				n = split(ENVIRON["PAGES_FOREIGN"], f, "\n")
				for (i = 1; i <= n; i++) if (f[i] != "") skip[f[i]] = 1
			}
			index($0, "knowledge-base/") != 1 || ($0 in skip) { next }
			/^knowledge-base\/tasks\/[^\/]+\// { next }
			{ print }
		' <<EOF
$changed
EOF
		)
		if [ -n "$pages" ] && [ -n "$folder_only" ]; then
			folder_only="$ROLE runs before the plan, task folder and the knowledge-base/ pages it changed"
		fi
	fi
	candidates="$declared
$pages
knowledge-base/tasks/$TASK"
	set -f
	set --
	while IFS= read -r path; do
		case "$path" in
		'' | /* | :* | ..* | */../* | */..) continue ;;
		esac
		[ -n "$(git ls-files -c -o --exclude-standard -- "$path")" ] || continue
		set -- "$@" "$path"
	done <<EOF
$candidates
EOF
	[ $# -gt 0 ] || { echo "nothing to checkpoint"; exit 0; }

	git add -A -- "$@"
	if git diff --cached --quiet -- "$@"; then
		echo "nothing to checkpoint"
		exit 0
	fi
	subject="$PREFIX$ROLE"
	[ -z "$NOTE" ] || subject="$subject, $NOTE"
	git commit -q -m "$subject" -- "$@"
	echo "✓ checkpoint $(git rev-parse --short HEAD): $subject"
	[ -z "$folder_only" ] || echo "  $folder_only"
	exit 0
fi

mine=$(git log --format='%H%x09%s' HEAD | awk -F'\t' -v p="$PREFIX" 'index($2, p) == 1 { print $1 }')
if [ -z "$mine" ]; then
	echo "no checkpoints of $TASK on this branch"
	exit 0
fi
count=$(printf '%s\n' "$mine" | wc -l | tr -d ' ')
first=$(printf '%s\n' "$mine" | tail -n 1)

[ -n "$BRANCH" ] || { echo "✗ HEAD is detached, so the checkpoints are left as they are" >&2; exit 1; }
if ! before=$(git rev-parse --verify -q "$first^"); then
	echo "✗ the first checkpoint of $TASK is a root commit, so the checkpoints are left as they are" >&2
	exit 1
fi
if [ -n "$(git rev-list --merges "$before..HEAD")" ]; then
	echo "✗ a merge commit sits after the first checkpoint of $TASK, so the checkpoints are left as they are" >&2
	exit 1
fi
foreign=$(git log --format='%h %s' "$before..HEAD" | awk -v p="$PREFIX" 'index(substr($0, index($0, " ") + 1), p) != 1 { print; exit }')
if [ -n "$foreign" ]; then
	echo "✗ $foreign is not a checkpoint of $TASK, so the checkpoints are left as they are" >&2
	exit 1
fi
if upstream=$(git rev-parse --verify -q '@{upstream}' 2>/dev/null) && git merge-base --is-ancestor "$first" "$upstream"; then
	echo "✗ the first checkpoint of $TASK is already on the upstream of $BRANCH, so the checkpoints are left as they are" >&2
	exit 1
fi

git reset -q --soft "$before"
echo "✓ squashed $count checkpoint(s) of $TASK, HEAD is now $(git rev-parse --short HEAD) and the work is staged"
