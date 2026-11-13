#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: learn-gate.sh <project-dir> <task-name>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK="$PROJECT/knowledge-base/tasks/$2"

if [ ! -d "$TASK" ]; then
	echo "✗ /baozi-learn cannot run." >&2
	echo >&2
	echo "No such task: $2" >&2
	exit 2
fi

if [ -f "$TASK/summary.md" ]; then
	if ! out=$(sh "$CLAUDE_DIR/scripts/summary-check.sh" "$PROJECT" "$2" 2>&1); then
		echo "✗ /baozi-learn cannot run." >&2
		echo >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	exit 0
fi

has_answer() {
	awk '
		{
			gsub(/^[ \t]+|[ \t]+$/, "")
			sub(/^[-*][ \t]+/, "")
			sub(/^\[[ xX]\][ \t]*/, "")
			if ($0 == "" || /^#/ || /\{\{/) next
			if (tolower($0) ~ /^(todo|tbd|fixme|\.\.\.|…|none|n\/a)[.:]?$/) next
			found = 1
		}
		END { exit !found }
	'
}

section_filled() {
	[ -f "$TASK/$1" ] || return 1
	awk -v part=section -v name="$2" -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$TASK/$1" | has_answer
}

for step in learn ship; do
	if reason=$(sh "$CLAUDE_DIR/scripts/task-step.sh" "$PROJECT" "$2" "$step" 2>/dev/null); then
		echo "✓ The $step step is skipped by the user: $reason"
		exit 0
	fi
done

if [ -f "$TASK/requirement.md" ] && awk -v html_comment_filter=1 \
	-f "$CLAUDE_DIR/scripts/html-comment.awk" "$TASK/requirement.md" \
	| sed -n 's/^On hold:[[:space:]]*//p' | has_answer; then
	exit 0
fi
if section_filled progress.md 'Blocked on'; then
	exit 0
fi
if section_filled resume.md 'Where it stopped' && section_filled resume.md State; then
	exit 0
fi

echo "✗ /baozi-learn cannot run." >&2
echo >&2
echo "This task has no summary.md or recorded stopping outcome." >&2
echo >&2
echo "Record the actual stopping reason in requirement.md's On hold line or" >&2
echo "progress.md's Blocked on section, or use /baozi-pause to record where it" >&2
echo "stopped and the working tree's state in resume.md." >&2
echo >&2
printf '  → /baozi-pause %s\n' "$2" >&2
exit 1
