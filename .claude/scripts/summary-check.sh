#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: summary-check.sh <project-dir> <task-name>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK="$PROJECT/knowledge-base/tasks/$2"
SUMMARY="$TASK/summary.md"
TEMPLATE="$CLAUDE_DIR/templates/task-lifecycle/summary.md"

if [ ! -f "$SUMMARY" ]; then
	echo "✗ This task has no summary.md." >&2
	echo >&2
	echo "  → /baozi-handover" >&2
	exit 1
fi

NEXT=/baozi-handover
kind=$(awk -v part=field -v name=Kind -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$SUMMARY")
case "$kind" in
quick)
	TEMPLATE="$CLAUDE_DIR/templates/task-lifecycle/quick-summary.md"
	NEXT=/baozi-quick-change
	;;
investigation|prototype)
	TEMPLATE="$CLAUDE_DIR/templates/task-lifecycle/$kind-summary.md"
	NEXT=/baozi-task
	;;
esac

uncommented() {
	awk -v html_comment_filter=1 -f "$CLAUDE_DIR/scripts/html-comment.awk" "$1"
}

filled=$(uncommented "$SUMMARY" | awk '
	/^## / {
		if (heading != "") print heading "\t" real
		heading = $0
		sub(/[ \t]+$/, "", heading)
		real = 0
		next
	}
	heading != "" {
		text = $0
		gsub(/^[ \t]+|[ \t]+$/, "", text)
		if (text == "" || text ~ /\{\{/) next
		low = tolower(text)
		if (low ~ /^(todo|tbd|fixme|\.\.\.|…)$/) next
		real = 1
	}
	END { if (heading != "") print heading "\t" real }
')

problems=""
add() {
	problems="$problems  ✗ $1
"
}

required=$(sh "$CLAUDE_DIR/scripts/summary-sections.sh" "$PROJECT" "$2")
headings=$(sed -n 's/[[:space:]]*$//; /^## /p' "$TEMPLATE")
optional=$(awk '/^## / { h = $0; sub(/[ \t]+$/, "", h); next } h != "" && /summary:optional/ { print h }' "$TEMPLATE")
headings=$(printf '%s\n%s\n' "$headings" "$required" | awk 'NF && !seen[$0]++')
set -f
oldifs=$IFS
IFS='
'
for h in $headings; do
	case "$h" in
	'## Rollback'|'## Merge danger'|'## Handover checklist')
		if ! printf '%s\n' "$required" | grep -qxF -- "$h"; then continue; fi
		;;
	esac
	state=$(printf '%s\n' "$filled" | awk -F'\t' -v h="$h" '$1 == h { print $2; exit }')
	if printf '%s\n' "$optional" | grep -qxF -- "$h"; then state=1; fi
	case "$state" in
	1) ;;
	0) add "$h is empty or holds only a placeholder" ;;
	*) add "$h is missing" ;;
	esac
done
IFS=$oldifs
set +f

# A count, because a reworded criterion would fail a text match.
criteria() {
	uncommented "$1" | awk '/^## / { inside = ($0 ~ /^## Acceptance criteria[[:space:]]*$/); next } inside && /^- \[/'
}
lines=$(criteria "$SUMMARY")
unticked=$(printf '%s\n' "$lines" | grep -E '^- \[ \]' | head -n 1 || true)
[ -z "$unticked" ] || add "## Acceptance criteria has an unticked line: $unticked"
bare=$(printf '%s\n' "$lines" | grep -E '^- \[[xX]\]' | grep -v 'Evidence:[[:space:]]*[^[:space:]]' | head -n 1 || true)
[ -z "$bare" ] || add "## Acceptance criteria has a line with no Evidence: $bare"
if [ -f "$TASK/requirement.md" ]; then
	want=$(criteria "$TASK/requirement.md" | grep -cE '^- \[.\][[:space:]]*[^[:space:]]' || true)
	have=$(printf '%s\n' "$lines" | grep -E '^- \[[xX]\]' | grep -c 'Evidence:[[:space:]]*[^[:space:]]' || true)
	[ "$have" -ge "$want" ] || add "## Acceptance criteria proves $have of the $want criteria in requirement.md"
fi

if [ "$NEXT" = /baozi-handover ]; then
	stray=$(uncommented "$SUMMARY" | awk '/^## / { inside = ($0 ~ /^## Open items[[:space:]]*$/); next } inside && /^[-*] / && !/^- (Danger|Test Result):[[:space:]]*[^[:space:]]/' | head -n 1)
	[ -z "$stray" ] || add "## Open items has a line that is not Danger: or Test Result: $stray"
fi

if [ -f "$TASK/test-report.md" ]; then
	# The PR text is drafted from summary.md, so a reviewer must see the Waived: line
	# that says the task shipped untested.
	waived=$(grep -E '^Waived:[[:space:]]*[^[:space:]]' "$TASK/test-report.md" | head -n 1 || true)
	if [ -n "$waived" ] && ! grep -qF -- "$waived" "$SUMMARY"; then
		add "test-report.md's waiver is not copied in: $waived"
	fi
fi

[ -z "$problems" ] && exit 0

echo "✗ summary.md is incomplete:" >&2
printf '%s' "$problems" >&2
echo >&2
if [ "$NEXT" = /baozi-handover ]; then
	echo "Why this is blocked: the PR text is drafted from summary.md. A section" >&2
	echo "left empty is a question the reviewer has to ask, and a missing waiver" >&2
	echo "hides that the task shipped without tests." >&2
else
	echo "Why this is blocked: summary.md is the record of this $kind task, and" >&2
	echo "/baozi-learn draws its lesson from it. A section left empty is a question" >&2
	echo "the next reader has to ask." >&2
fi
echo >&2
echo "  → $NEXT" >&2
exit 1
