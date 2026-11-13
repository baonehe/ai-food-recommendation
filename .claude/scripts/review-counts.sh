#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: review-counts.sh <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*)
		echo "Task name must not contain '/' or '..': $2" >&2
		exit 2
		;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REVIEW="$PROJECT/knowledge-base/tasks/$2/review.md"

[ -f "$REVIEW" ] || exit 0

rc=0
out=$(sh "$CLAUDE_DIR/scripts/review-gate.sh" "$PROJECT" "$2" 2>&1) || rc=$?
case $rc in
0|1) ;;
*) printf '%s\n' "$out" >&2; exit "$rc" ;;
esac

awk -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW" | awk -F'\t' '
	$1 == "DOMAIN" && !($2 in count) { order[++n] = $2; count[$2] = 0 }
	$1 == "OK" && $2 == "🔴" && $5 == 0 { count[$3]++ }
	END {
		if (!n) exit
		print "| Domain | Blocking |"
		print "| --- | --- |"
		for (i = 1; i <= n; i++) printf "| %s | %d |\n", order[i], count[order[i]]
	}
'
