#!/bin/sh
set -eu
LC_ALL=C
export LC_ALL

usage() {
	cat >&2 <<'EOT'
usage: flow-time.sh <task-folder>

Reads the Log section of <task-folder>/flow.md and prints <name><TAB><minutes>
for each role, longest first, then "total" and "stops".

A send line opens a span for its role. The span ends at the next send, result,
stop, or done line, and its minutes go to the role. A span still open at the
end of the log counts nothing, and so does a result with no open span.

The number after "stops" counts each time the flow held for the user. A stop
line is one. So is a result line that names a hold, with "waiting for the user"
or "holding for the user" in its text, unless the next log line is a stop line,
which counts that hold alone. A log written before holds logged a stop line
still counts them.

Exit 0 on success, 1 when the folder or its flow.md is missing, 2 on a bad
argument.
EOT
	exit 2
}

[ $# -eq 1 ] || usage
case "$1" in
-h | --help) usage ;;
esac
[ -d "$1" ] || { echo "✗ no such directory: $1" >&2; exit 1; }
FLOW="$1/flow.md"
[ -f "$FLOW" ] || { echo "✗ no flow.md in $1" >&2; exit 1; }

TAB=$(printf '\t')

out=$(awk -v tab="$TAB" '
function epoch(ts,   y, m, d, era, yoe, doy, doe) {
	y = substr(ts, 1, 4) + 0
	m = substr(ts, 6, 2) + 0
	d = substr(ts, 9, 2) + 0
	if (m <= 2) y--
	era = int(y / 400)
	yoe = y - era * 400
	doy = int((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + d - 1
	doe = yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
	return (era * 146097 + doe - 719468) * 86400 + substr(ts, 12, 2) * 3600 + substr(ts, 15, 2) * 60 + substr(ts, 18, 2)
}
function close_span(at) {
	if (open != "") secs[open] += at - start
	open = ""
}
$0 == "## Log" { in_log = 1; next }
/^## / { in_log = 0 }
in_log && /^- [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z [a-z-]+: / {
	at = epoch(substr($0, 3, 20))
	event = $3
	sub(/:$/, "", event)
	if (event == "send" || event == "result" || event == "stop" || event == "done") close_span(at)
	if (pending && event != "stop") stops++
	pending = 0
	if (event == "stop") stops++
	if (event == "result" && ($0 ~ /waiting for the user/ || $0 ~ /holding for the user/)) pending = 1
	if (event == "send") {
		role = $4
		sub(/,$/, "", role)
		open = role
		start = at
		if (!(role in secs)) { secs[role] = 0 }
	}
}
END {
	if (pending) stops++
	total = 0
	for (r in secs) {
		printf "r%s%s%s%.1f\n", tab, r, tab, secs[r] / 60
		total += secs[r]
	}
	printf "s%stotal%s%.1f\n", tab, tab, total / 60
	printf "s%sstops%s%d\n", tab, tab, stops + 0
}
' "$FLOW")

printf '%s\n' "$out" | grep "^r$TAB" | sort -t "$TAB" -k3,3nr -k2,2 | cut -f2,3
printf '%s\n' "$out" | grep "^s$TAB" | cut -f2,3
