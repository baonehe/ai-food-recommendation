#!/bin/sh
set -eu

[ $# -eq 0 ] || { echo "usage: agentic-mermaid-check.sh" >&2; exit 2; }

found=""

for bin in am agentic-mermaid; do
	if [ -z "$found" ] && command -v "$bin" >/dev/null 2>&1; then
		found="$bin on PATH"
	fi
done

# --no-install refuses to reach the network, so this succeeds only when the
# package is already cached locally.
if [ -z "$found" ] && command -v npx >/dev/null 2>&1 \
	&& npx --no-install agentic-mermaid --help >/dev/null 2>&1; then
	found="npx agentic-mermaid (cached)"
fi

if [ -z "$found" ]; then
	echo "✗ agentic-mermaid CLI not found."
	echo
	echo "Neither \`am\` nor \`agentic-mermaid\` is on PATH, and no cached copy"
	echo "is reachable through \`npx --no-install\`."
	echo
	echo "Set up one of:"
	echo "  → npm install -g agentic-mermaid"
	echo "  → npx agentic-mermaid --help   (caches it for future --no-install runs)"
	exit 1
fi

echo "✓ agentic-mermaid CLI found: $found"
exit 0
