#!/bin/sh
# usage: help-summary.sh
#
# Prints the summary of the user guide, which is the "> [!SUMMARY]" callout of
# .claude/GUIDE.md with the "> " prefix and the marker line removed. /baozi-help
# prints it, so the command and the guide share one text.
#
# Exit 0 on success, 1 when the guide or its summary is missing, 2 on a bad argument.
set -eu

[ $# -eq 0 ] || { echo "usage: help-summary.sh" >&2; exit 2; }

GUIDE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)/GUIDE.md
if [ ! -f "$GUIDE" ]; then
	echo "help-summary.sh: the user guide is missing: $GUIDE" >&2
	exit 1
fi

out=$(awk '
	/^> \[!SUMMARY\]/ { on = 1; next }
	on && !/^>/ { exit }
	on { sub(/^> ?/, ""); print }
' "$GUIDE")

if [ -z "$out" ]; then
	echo "help-summary.sh: $GUIDE has no [!SUMMARY] callout, so there is no summary to print" >&2
	exit 1
fi

printf '%s\n' "$out"
