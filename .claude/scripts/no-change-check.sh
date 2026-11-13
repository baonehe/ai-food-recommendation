#!/bin/sh
set -eu

RECORD=0
[ "${1:-}" = --record ] && { RECORD=1; shift; }
[ $# -eq 2 ] || { echo "usage: no-change-check.sh [--record] <project-dir> <task-name>" >&2; exit 2; }
case "$2" in
*/*|*..*) echo "✗ task name must not contain '/' or '..': $2" >&2; exit 2 ;;
esac

PROJECT=$(CDPATH= cd -- "$1" && pwd)
cd "$PROJECT"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
	echo "✗ not a git repository: $PROJECT" >&2
	exit 2
}

NEW_NAME="baozi/no-change-$2" OLD_NAME="baoos/no-change-$2"
BASEFILE=$(git rev-parse --git-path "$NEW_NAME")
READFILE=$BASEFILE
[ -f "$BASEFILE" ] || READFILE=$(git rev-parse --git-path "$OLD_NAME")
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

snapshot() {
	GIT_INDEX_FILE="$TMP/index" git add -A >/dev/null 2>&1
	GIT_INDEX_FILE="$TMP/index" git write-tree
	rm -f "$TMP/index"
}

if [ "$RECORD" -eq 1 ]; then
	mkdir -p "$(dirname -- "$BASEFILE")"
	snapshot > "$BASEFILE"
	exit 0
fi

note=
baseline=
if [ ! -f "$READFILE" ]; then
	note="no baseline for this task"
else
	baseline=$(cat "$READFILE")
	if ! git cat-file -e "$baseline^{tree}" 2>/dev/null; then
		note="baseline $baseline for this task is gone"
		baseline=
	fi
fi

FOLDER="knowledge-base/tasks/$2/"
refused=0
# Both sides of a rename count, since the old path changed too.
paths=$(git -c core.quotePath=false status --porcelain -uall |
	awk '{ p = substr($0, 4); if (substr($0, 1, 2) ~ /[RC]/ && (i = index(p, " -> ")) > 0) {
		print substr(p, 1, i - 1); p = substr(p, i + 4) } print p }' |
	sed 's/^"//; s/"$//')
[ -z "$baseline" ] || paths=$(git -c core.quotePath=false diff-tree -r --name-only --no-renames "$baseline" "$(snapshot)")
while IFS= read -r p; do
	[ -n "$p" ] || continue
	case "$p" in
	# task-dashboard-hook.sh rewrites the dashboard whenever a task file is saved.
	"$FOLDER"*|knowledge-base/tasks/README.md) ;;
	*) printf '✗ %s changed outside the task folder\n' "$p"; refused=1 ;;
	esac
done <<PATHS
$paths
PATHS

[ "$refused" -eq 0 ] || [ -z "$note" ] || printf '✗ %s, so every change outside the task folder counts\n' "$note"

exit "$refused"
