#!/bin/sh
set -eu

[ $# -eq 1 ] && [ -f "$1" ] || { echo "usage: plan-age.sh <plan-file>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# $BAOOS_TODAY, when set, keeps a test from changing with the calendar.
today=${BAOOS_TODAY:-$(date +%Y-%m-%d)}

updated=$(awk -v part=field -v name=Updated -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$1")
checked=$(awk -v part=field -v name="Checked against code" -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$1")
if [ -z "$updated" ]; then
	updated=$(sed -n '1,10s/.*Updated: \([0-9-]*\).*/\1/p' "$1" | head -n 1)
fi

# The civil-date day number, because BSD date has no -d.
awk -v today="$today" -v updated="$updated" -v checked="$checked" '
function valid(d) { return d ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ }
function day(d,   y, m, dd, era, yoe, doy) {
	y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0
	if (m <= 2) y--
	era = int(y / 400); yoe = y - era * 400
	doy = int((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + dd - 1
	return era * 146097 + yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
}
BEGIN {
	if (!valid(today)) { print "plan-age.sh: today is not a date: " today > "/dev/stderr"; exit 2 }
	best = ""
	if (valid(updated)) { best = day(updated); name = "Updated" }
	if (valid(checked) && (best == "" || day(checked) > best)) { best = day(checked); name = "Checked against code" }
	if (best == "") { print "plan-age.sh: no readable Updated date" > "/dev/stderr"; exit 3 }
	age = day(today) - best
	if (age < 0) age = 0
	printf "%d\t%s\n", age, name
	exit (age >= 2 ? 4 : 0)
}'
