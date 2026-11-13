#!/bin/sh
set -eu

PROJECT=$(CDPATH= cd -- "${1:-.}" && pwd)

found=""
for f in "$PROJECT/.mcp.json" "$HOME/.claude.json"; do
	if [ -z "$found" ] && [ -f "$f" ] && grep -q '"plane"[[:space:]]*:' "$f"; then
		found="$f"
	fi
done

if [ -z "$found" ]; then
	echo "✗ Plane MCP config not found."
	echo
	echo "None of these show a plane server entry:"
	echo "  - $PROJECT/.mcp.json"
	echo "  - \$HOME/.claude.json"
	echo
	echo "Add the server once for every project, with your own values, then restart Claude Code:"
	echo "  → claude mcp add --scope user plane -e PLANE_API_KEY=<api-key> -e PLANE_BASE_URL=<https://your-plane-host> -e PLANE_WORKSPACE_SLUG=<workspace-slug> -- uvx plane-mcp-server@0.3.5 stdio"
	echo
	echo "Create the API key in Plane under Profile settings, API tokens. uvx comes with uv."
	exit 1
fi

echo "✓ Plane MCP config found: $found"
echo "  This confirms configuration, not a live connection. If the"
echo "  mcp__plane__* tools aren't listed for this session, the server"
echo "  still needs to actually start."
exit 0
