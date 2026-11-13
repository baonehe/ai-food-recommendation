#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: kb-dashboard.sh <project-dir>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
VERSION=$(cat "$CLAUDE_DIR/VERSION" 2>/dev/null || echo unknown)

rows=$(sh "$CLAUDE_DIR/scripts/kb-status.sh" "$PROJECT")

section() {
	printf '%s\n' "$rows" | awk -F'\t' -v t="$1" -v h="$2" '$1==t{
		if (!n++) printf("\n## %s\n\n", h)
		mark = ($2=="filled" ? "x" : ($2=="na" ? "-" : " "))
		printf("- [%s] %s\n", mark, $3)
	}'
}

{
	printf '# Knowledge Base\n\n'
	printf 'Built with Baozi %s.\n\n' "$VERSION"
	printf 'Fill top to bottom. `/baozi-task`, `/baozi-plan` and `/baozi-implement` stay blocked\n'
	printf 'until every item under **Required** is ticked.\n\n'
	printf '`[-]` marks a section this project does not have.\n'

	section required "Required"
	section week1    "First week"
	section later    "When you touch it"

	printf '\n## Writing rules\n\n'
	printf -- '- Record what the code cannot tell you. For what it can, write a\n'
	printf '  `Source:` line pointing at the file instead of copying it.\n'
	printf -- '- Client documentation is linked, never copied.\n'
	printf -- '- `tasks/` is a work log. Never cite it as knowledge.\n'
	printf -- '- Pages outside **Required** are created the first time\n'
	printf '  `/baozi-knowledge <section>` opens them. No database, no HTTP API, no\n'
	printf '  Docker? Mark that section not applicable there instead.\n'
	printf -- '- Update through `/baozi-knowledge <section>`, not by hand, so this\n'
	printf '  dashboard stays accurate.\n'
} > "$KB/README.md"

echo "✓ dashboard updated"
