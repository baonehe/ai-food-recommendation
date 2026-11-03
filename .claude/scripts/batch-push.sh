#!/bin/sh
# The user authorized these pushes once at /b-batch start. Only a fast-forward of
# the task's own recorded branch goes out, never forced, never skipping hooks.
set -eu

[ $# -eq 1 ] || { echo "usage: batch-push.sh <worktree>" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STORE="$SCRIPTS/batch-store.sh"

here=$(sh "$STORE" here "$1") || { echo "✗ $1 is not a batch worktree; push with git and let the user answer" >&2; exit 1; }
bdir=$(printf '%s' "$here" | cut -f1)
task=$(printf '%s' "$here" | cut -f2)

case " $(sh "$STORE" get "$bdir" batch authorized) " in
*" $task "*) ;;
*) echo "✗ the batch's authorization does not name $task" >&2; exit 1 ;;
esac

[ "$(sh "$STORE" get "$bdir" "$task" blocked)" != "paused by the user" ] ||
	{ echo "✗ $task is paused; /b-batch resume lets it push again" >&2; exit 1; }
[ "$(sh "$STORE" get "$bdir" "$task" stage)" != cancelled ] ||
	{ echo "✗ $task is cancelled, so it pushes nothing more" >&2; exit 1; }

branch=$(sh "$STORE" get "$bdir" "$task" branch)
current=$(git -C "$1" symbolic-ref -q --short HEAD || true)
[ -n "$branch" ] && [ "$current" = "$branch" ] ||
	{ echo "✗ the worktree is on '${current:-a detached HEAD}', not the task branch '$branch'" >&2; exit 1; }

git -C "$1" push -u origin "refs/heads/$branch:refs/heads/$branch"
sh "$STORE" set "$bdir" "$task" "pushed_at=$(date +%s)" "head=$(git -C "$1" rev-parse HEAD)"
