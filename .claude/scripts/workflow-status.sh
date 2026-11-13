#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: workflow-status.sh <project-dir>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)

# Each command's description is read from its own frontmatter, so workflow.yml
# keeps no second copy to drift against.
descriptions=$(
	for f in "$CLAUDE_DIR"/commands/*.md "$CLAUDE_DIR"/skills/baozi-*/SKILL.md; do
		[ -f "$f" ] || continue
		name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -n 1)
		desc=$(sed -n 's/^description:[[:space:]]*//p' "$f" | head -n 1)
		[ -n "$name" ] && printf '%s\t%s\n' "$name" "$desc"
	done
)

sh "$CLAUDE_DIR/scripts/task-list.sh" "$PROJECT" | while IFS="$(printf '\t')" read -r task state next kind; do
	case "$next" in
	-)
		printf '%s  state=%s\n' "$task" "$state"
		;;
	/*)
		cmd=${next#/}
		desc=$(printf '%s\n' "$descriptions" | awk -F'\t' -v c="${cmd%% *}" '$1 == c { print $2; exit }')
		printf '%s  state=%s  → /%s: %s\n' "$task" "$state" "$cmd" "$desc"
		;;
	esac
done
