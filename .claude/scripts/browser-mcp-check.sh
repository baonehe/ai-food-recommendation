#!/bin/sh
# Only evidence on disk is checked. Whether the server is live in this session
# is a runtime fact no script can see.
set -eu

PROJECT=$(CDPATH= cd -- "${1:-.}" && pwd)

found=""

if [ -z "$found" ] && [ -f "$PROJECT/.mcp.json" ] && grep -q '"chrome-devtools"' "$PROJECT/.mcp.json"; then
	found="$PROJECT/.mcp.json"
fi

# grep cannot tell which project a local-scope entry belongs to, so an entry
# made for another project also passes.
if [ -z "$found" ] && [ -f "$HOME/.claude.json" ] && grep -q '"chrome-devtools"' "$HOME/.claude.json"; then
	found="$HOME/.claude.json"
fi

if [ -z "$found" ] && [ -f "$HOME/.claude/plugins/installed_plugins.json" ] && grep -q 'chrome-devtools-mcp' "$HOME/.claude/plugins/installed_plugins.json"; then
	found="the chrome-devtools-mcp plugin"
fi

if [ -z "$found" ]; then
	echo "✗ Chrome DevTools MCP config not found."
	echo
	echo "None of these show a chrome-devtools entry:"
	echo "  - $PROJECT/.mcp.json"
	echo "  - \$HOME/.claude.json"
	echo "  - \$HOME/.claude/plugins/installed_plugins.json"
	echo
	echo "Set up one of:"
	echo '  → .mcp.json: { "mcpServers": { "chrome-devtools": { "command": "npx", "args": ["-y", "chrome-devtools-mcp@latest", "--isolated"] } } }'
	echo "  → claude mcp add --scope user chrome-devtools -- npx -y chrome-devtools-mcp@latest --isolated"
	echo "  → /plugin install chrome-devtools-mcp@claude-plugins-official"
	exit 1
fi

echo "✓ Chrome DevTools MCP config found: $found"
echo "  This confirms configuration, not a live connection. If the"
echo "  mcp__chrome-devtools__* tools aren't listed for this session,"
echo "  the server still needs to actually start."
exit 0
