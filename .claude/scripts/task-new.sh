#!/bin/sh
set -eu

USAGE="usage: task-new.sh [--kind hotfix|fix|quick|investigation|prototype] <project-dir> <slug>"
KIND=
if [ "${1:-}" = --kind ]; then
	case "${2:-}" in
	hotfix|fix|quick|investigation|prototype) KIND=$2 ;;
	*) echo "$USAGE" >&2; exit 2 ;;
	esac
	shift 2
fi

[ $# -eq 2 ] || { echo "$USAGE" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
SLUG=$2
DATE=$(date +%F)
REL="tasks/$DATE-$SLUG"
DIR="$KB/$REL"

if [ -d "$DIR" ]; then
	echo "✗ task already exists: $REL" >&2
	exit 1
fi

mkdir -p "$DIR"
case "$KIND" in
quick|investigation|prototype)
	case "$KIND" in
	investigation|prototype)
		if git -C "$PROJECT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
			sh "$CLAUDE_DIR/scripts/no-change-check.sh" --record "$PROJECT" "$(basename "$DIR")" ||
				echo "✗ task-new.sh could not record the no-change baseline for $REL" >&2
		fi
		;;
	esac
	printf '%s\n' "$REL"
	exit 0
	;;
esac
sed -e "s|{{SLUG}}|$SLUG|g" -e "s|{{DATE}}|$DATE|g" -e "s|Kind \`\`|Kind \`$KIND\`|" \
	"$CLAUDE_DIR/templates/task-lifecycle/requirement.md" > "$DIR/requirement.md"
cp "$CLAUDE_DIR/templates/task-lifecycle/steps.yml" "$DIR/steps.yml"
sh "$CLAUDE_DIR/scripts/task-step.sh" --set "$PROJECT" "$(basename "$DIR")" requirement Draft
if [ -n "$KIND" ]; then
	sed -e "s|{{SLUG}}|$SLUG|g" -e "s|{{DATE}}|$DATE|g" -e "s|{{KIND}}|$KIND|g" \
		"$CLAUDE_DIR/templates/task-lifecycle/plan.md" > "$DIR/plan.md"
	sh "$CLAUDE_DIR/scripts/task-step.sh" --set "$PROJECT" "$(basename "$DIR")" plan Draft
fi

# This write goes through the shell, so the PostToolUse hook never sees it.
sh "$CLAUDE_DIR/scripts/task-dashboard.sh" "$PROJECT" >/dev/null

printf '%s\n' "$REL"
