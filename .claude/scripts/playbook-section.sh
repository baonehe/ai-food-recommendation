#!/bin/sh
set -eu

usage() {
	echo "usage: playbook-section.sh <kind> <command>" >&2
	exit 2
}

[ $# -eq 2 ] || usage

KIND=$1
CMD=${2#/}

case "$KIND" in
''|*/*|*..*) echo "✗ kind must be a playbook name without '/' or '..': $KIND" >&2; exit 2 ;;
esac
case "$CMD" in
baozi-[a-z]*) ;;
*) echo "✗ command must look like baozi-plan: $2" >&2; exit 2 ;;
esac

BOOKS=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)/playbooks
[ -f "$BOOKS/$KIND.md" ] || {
	echo "✗ no playbook named $KIND in $BOOKS" >&2
	exit 2
}

awk -v want="### In \`/$CMD\`" '
	/^```/ { fence = !fence }
	!fence && $0 == want { inside = 1; pend = 0; print; next }
	!fence && /^#+[ \t]/ { inside = 0 }
	inside {
		if ($0 ~ /^[ \t]*$/) { pend++; next }
		for (; pend > 0; pend--) print ""
		print
	}
' "$BOOKS/$KIND.md"
