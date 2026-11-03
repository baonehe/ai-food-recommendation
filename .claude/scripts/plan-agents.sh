#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: plan-agents.sh <project-dir> <task-name>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
PLAN="$PROJECT/knowledge-base/tasks/$2/plan.md"

if [ ! -f "$PLAN" ]; then
	echo "✗ no plan.md for task: $2" >&2
	exit 1
fi

awk -v part=section -v name=Agents -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$PLAN" | awk '
	{
		line = $0
		sub(/^[ \t]+/, "", line)
		sub(/[ \t]+$/, "", line)
		row = line
		if (!sub(/^-[ \t]+/, "", row)) { bad = bad "  ✗ not a `- <role> <mode>` row: " line "\n"; next }
		if (row ~ /^`[^`]+`$/) row = substr(row, 2, length(row) - 2)
		if (split(row, w, /[ \t]+/) != 2) { bad = bad "  ✗ not a `- <role> <mode>` row: " line "\n"; next }
		if (w[1] !~ /^(session|coder|tester|reviewer|shipper)$/) {
			bad = bad "  ✗ unknown role " w[1] ", not session, coder, tester, reviewer, or shipper: " line "\n"
			next
		}
		if (w[2] !~ /^(tab|pane|subagent)$/) {
			bad = bad "  ✗ unknown mode " w[2] ", not tab, pane, or subagent: " line "\n"
			next
		}
		if (w[1] in seen) {
			bad = bad "  ✗ role " w[1] " is listed twice: " line "\n"
			next
		}
		seen[w[1]] = 1
		if (w[2] == "subagent") sub_line = line
		n++
		out = out w[1] "\t" w[2] "\n"
	}
	END {
		if (sub_line != "" && n > 1) bad = bad "  ✗ a subagent row must be the only row: " sub_line "\n"
		if (bad != "") { printf "✗ ## Agents in plan.md is invalid:\n%s", bad > "/dev/stderr"; exit 1 }
		if (n == 0) out = "session\ttab\n"
		printf "%s", out
	}
'
