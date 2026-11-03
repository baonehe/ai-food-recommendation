#!/bin/sh
set -eu

NEXT_ONLY=0
if [ "${1:-}" = "--next" ]; then
	NEXT_ONLY=1
	shift
fi

[ $# -eq 1 ] || { echo "usage: plan-progress.sh [--next] <plan-file>" >&2; exit 2; }
PLAN="$1"

[ -f "$PLAN" ] || { echo "✗ no such plan file: $PLAN" >&2; exit 1; }
grep -q '^## Task [0-9][0-9]*:' "$PLAN" || {
	echo "✗ no '## Task N:' headings in $PLAN" >&2
	exit 1
}

awk -v next_only="$NEXT_ONLY" '
	function flush(   state) {
		if (num == "") return
		state = (total == 0 || checked == total) ? "done" : "pending"
		if (next_only) {
			if (state == "pending" && !printed) { print num "\t" title; printed = 1 }
		} else {
			print num "\t" title "\t" state
		}
		num = ""
	}
	# A plan that documents another plan quotes `## Task N:` headings and
	# `- [ ]` steps inside fenced blocks. Those are illustration, not progress:
	# counting them reports tasks that do not exist and steps nobody can tick.
	/^[ \t]*```/ { fence = !fence; next }
	fence { next }
	/^## Task [0-9]+:/ {
		flush()
		num = $0; sub(/^## Task /, "", num); sub(/:.*/, "", num)
		title = $0; sub(/^## Task [0-9]+: */, "", title)
		total = 0; checked = 0
		next
	}
	/^## / { flush(); next }
	num != "" && /^- \[[ xX]\]/ {
		total++
		if ($0 ~ /^- \[[xX]\]/) checked++
	}
	END { flush() }
' "$PLAN"
