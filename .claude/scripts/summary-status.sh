#!/bin/sh
set -eu

usage="usage: summary-status.sh <project-dir> <task-name> [--reopen]"
[ $# -eq 2 ] || { [ $# -eq 3 ] && [ "$3" = --reopen ]; } || { echo "$usage" >&2; exit 2; }
case "$2" in
''|*[!A-Za-z0-9_-]*) echo "Invalid task name: $2" >&2; exit 2 ;;
esac
TASK=$2
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REL="knowledge-base/tasks/$2/summary.md"
SUMMARY="$PROJECT/$REL"

set_status() {
	sh "$SCRIPTS/task-step.sh" --set "$PROJECT" "$TASK" ship "$1"
}

CURRENT=''
[ ! -f "$SUMMARY" ] || CURRENT=$(sh "$SCRIPTS/task-step.sh" --status "$PROJECT" "$2" ship)

if [ $# -eq 3 ]; then
	[ -f "$SUMMARY" ] || { echo "No summary.md to reopen: $REL" >&2; exit 1; }
	[ "$CURRENT" != Draft ] || exit 0
	set_status Draft
	exit 0
fi

[ -f "$SUMMARY" ] || exit 0
[ "$CURRENT" != Merged ] || exit 0
git -C "$PROJECT" diff --quiet HEAD -- "$REL" 2>/dev/null || exit 0

SHA=$(git -C "$PROJECT" log -1 --format=%H -- "$REL")
[ -n "$SHA" ] || exit 0
PRS=$(sh "$SCRIPTS/git-host.sh" prs-of "$PROJECT" "$SHA")
[ -n "$PRS" ] || exit 0
MERGED=0
TAB=$(printf '\t')
while IFS="$TAB" read -r id url title; do
	STATE=$(sh "$SCRIPTS/git-host.sh" status "$PROJECT" "$id")
	if printf '%s\n' "$STATE" | grep -qx 'state=merged'; then
		MERGED=1
		break
	fi
done <<EOF
$PRS
EOF
[ "$MERGED" -eq 1 ] || exit 0

set_status Merged
