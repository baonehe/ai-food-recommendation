#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: agentic-mermaid-render.sh <input.mmd|-> <output.svg>" >&2; exit 2; }

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CLAUDE_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
STYLE="$CLAUDE_DIR/templates/theme/agentic-mermaid-style.json"

INPUT=$1
OUTPUT=$2

sh "$SCRIPT_DIR/agentic-mermaid-check.sh" || exit 1

if [ "$INPUT" != "-" ] && [ ! -f "$INPUT" ]; then
	echo "✗ not found: $INPUT" >&2
	exit 2
fi

[ -f "$STYLE" ] || { echo "✗ missing style template: $STYLE" >&2; exit 1; }

if command -v am >/dev/null 2>&1; then
	AM="am"
elif command -v agentic-mermaid >/dev/null 2>&1; then
	AM="agentic-mermaid"
else
	AM="npx --no-install agentic-mermaid"
fi

$AM render "$INPUT" --format svg --style "architectural-plan,$STYLE" --output "$OUTPUT"
echo "✓ rendered: $OUTPUT"
