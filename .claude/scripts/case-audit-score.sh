#!/bin/sh
set -eu

usage() { echo "usage: case-audit-score.sh [--write] <run.md>" >&2; exit 2; }

write=0
if [ "${1:-}" = "--write" ]; then
	write=1
	shift
fi
[ $# -eq 1 ] || usage
[ -f "$1" ] || { echo "✗ no such record: $1" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
CATALOG="$CLAUDE_DIR/skills/bao-case-audit/catalog.md"
[ -f "$CATALOG" ] || { echo "✗ no catalog at $CATALOG" >&2; exit 2; }

# A grade with empty evidence counts as 0, because a grade without evidence is no
# grade. Group and core membership come from the catalog, never from the record.
block=$(awk '
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }

function join(list) { return list == "" ? "none" : substr(list, 3) }

# Tenths of a percent, rounded half up in integer arithmetic, so the result
# never depends on how printf rounds a binary fraction.
function pct(s, n,    d, t) {
	if (n == 0) return "not measured"
	d = 2 * n
	t = int((s * 2000 + d) / (2 * d))
	return sprintf("%d / %d = %d.%d%%", s, d, int(t / 10), t % 10)
}

# "x" leaves the case out, "e" is not a grade at all.
function grade(v, ev,    lv) {
	lv = tolower(v)
	if (lv == "n/a" || lv == "not measured") return "x"
	if (v !~ /^[012]$/) return "e"
	return ev == "" ? 0 : v + 0
}

# --- the catalog -------------------------------------------------------------

FNR == NR && /^### [A-Z]\. / {
	letter = substr($0, 5, 1)
	gname[letter] = substr($0, 5)
	gorder[++ng] = letter
	next
}

FNR == NR && /^\| [A-Z][0-9]+[ *|]/ {
	split($0, c, "|")
	cell = trim(c[2])
	split(cell, w, " ")
	id = w[1]
	ids[++nc] = id
	group[id] = substr(id, 1, 1)
	if (index(cell, "**core**")) core[id] = 1
	if (match(cell, /decided at [0-9]/)) decided[id] = substr(cell, RSTART + 11, 1) + 0
	next
}

FNR == NR { next }

# --- the record --------------------------------------------------------------

!found && /^\|[ \t]*ID[ \t]*\|[ \t]*Paper[ \t]*\|[ \t]*Paper evidence[ \t]*\|[ \t]*Run[ \t]*\|[ \t]*Run evidence[ \t]*\|/ {
	found = 1
	intable = 1
	next
}

intable && /^\|[ \t:|-]*$/ { next }

intable && /^\|/ {
	line = $0
	gsub(/\\\|/, "\001", line)
	n = split(line, c, "|")
	if (n < 6 || n > 7) {
		err[++ne] = sprintf("line %d has %d cells, not 5: %s", FNR, n - 2, $0)
		next
	}
	split(trim(c[2]), w, " ")
	id = w[1]
	seen[id]++
	if (seen[id] == 1) rorder[++nr] = id
	for (p = 1; p <= 2; p++) {
		v = trim(c[2 * p + 1])
		ev = trim(c[2 * p + 2])
		g[p, id] = grade(v, ev)
		if (g[p, id] == "e")
			err[++ne] = sprintf("%s: %s grade \"%s\" is not 0, 1, 2, N/A, or not measured", id, p == 1 ? "paper" : "run", v)
	}
	next
}

intable { intable = 0 }

# --- the score ---------------------------------------------------------------

END {
	if (!found) err[++ne] = "no grades table: no row | ID | Paper | Paper evidence | Run | Run evidence |"
	for (i = 1; i <= nr; i++) {
		id = rorder[i]
		if (!(id in group)) err[++ne] = id ": not in the catalog"
		else if (seen[id] > 1) err[++ne] = id ": listed " seen[id] " times"
	}
	if (found)
		for (i = 1; i <= nc; i++)
			if (!(ids[i] in seen)) err[++ne] = ids[i] ": missing from the grades table"
	if (ne) {
		for (i = 1; i <= ne; i++) printf "✗ %s\n", err[i] > "/dev/stderr"
		exit 1
	}

	ncore = 0
	for (i = 1; i <= nc; i++) if (ids[i] in core) ncore++

	for (p = 1; p <= 2; p++) {
		cnt[p] = 0; sum[p] = 0; below[p] = ""; unmeasured[p] = ""; nun[p] = 0
		open[p] = ""; nopen[p] = 0; dec[p] = ""
		for (i = 1; i <= nc; i++) {
			id = ids[i]
			v = g[p, id]
			L = group[id]
			if (v == "x") {
				if (id in core) { unmeasured[p] = unmeasured[p] ", " id; nun[p]++ }
				continue
			}
			cnt[p]++; sum[p] += v
			gn[p, L]++; gs[p, L] += v
			if (v >= 2) continue
			if (id in core) below[p] = below[p] ", " id
			if ((id in decided) && v == decided[id]) dec[p] = dec[p] ", " id
			else { open[p] = open[p] ", " id; nopen[p]++ }
		}
	}

	gap = ""
	for (i = 1; i <= nc; i++) {
		id = ids[i]
		if (g[1, id] != "x" && g[2, id] != "x" && g[2, id] < g[1, id]) gap = gap ", " id
	}

	if (below[2] != "") verdict = "Not effective"
	else if (nun[2] > 0) verdict = sprintf("pending: %d core %s not measured", nun[2], nun[2] == 1 ? "case" : "cases")
	else if (sum[2] * 100 >= 80 * 2 * cnt[2]) verdict = "Effective"
	else if (sum[2] * 100 >= 60 * 2 * cnt[2]) verdict = "Partly effective"
	else verdict = "Not effective"

	print "Derived by `case-audit-score.sh` from the grades table and the catalog. Rerun it after a grade changes; never edit these numbers by hand."
	print ""
	print "| Measure | Paper | Run |"
	print "| --- | --- | --- |"
	printf "| Cases graded | %d of %d | %d of %d |\n", cnt[1], nc, cnt[2], nc
	printf "| Coverage | %s | %s |\n", pct(sum[1], cnt[1]), pct(sum[2], cnt[2])
	for (k = 1; k <= ng; k++) {
		L = gorder[k]
		printf "| %s | %s | %s |\n", gname[L], pct(gs[1, L], gn[1, L]), pct(gs[2, L], gn[2, L])
	}
	printf "| Core cases below 2 | %s | %s |\n", join(below[1]), join(below[2])
	printf "| Core cases not graded | %s | %s |\n", join(unmeasured[1]), join(unmeasured[2])
	printf "| Below 2, open | %s | %s |\n", \
		nopen[1] ? nopen[1] ": " join(open[1]) : "none", \
		nopen[2] ? nopen[2] ": " join(open[2]) : "none"
	printf "| Below 2, decided | %s | %s |\n", join(dec[1]), join(dec[2])
	print ""
	print "Paper/run gap: " join(gap)
	print ""
	print "Verdict: " verdict
}
' "$CATALOG" "$1") || exit $?

if [ "$write" -eq 0 ]; then
	printf '%s\n' "$block"
	exit 0
fi

begins=$(grep -c '^<!-- score:begin -->$' "$1" || true)
ends=$(grep -c '^<!-- score:end -->$' "$1" || true)
if [ "$begins" -gt 1 ] || [ "$ends" -gt 1 ] || [ "$begins" != "$ends" ]; then
	echo "✗ $1 needs exactly one <!-- score:begin --> and one <!-- score:end --> line" >&2
	exit 1
fi

tmp=$(mktemp)
blockfile=$(mktemp)
trap 'rm -f "$tmp" "$blockfile"' EXIT
printf '%s\n' "$block" > "$blockfile"

awk -v blockfile="$blockfile" -v marked="$begins" '
function emit(   l) {
	print "<!-- score:begin -->"
	print ""
	while ((getline l < blockfile) > 0) print l
	close(blockfile)
	print ""
	print "<!-- score:end -->"
	done = 1
}
marked && /^<!-- score:begin -->$/ { emit(); skip = 1; next }
marked && /^<!-- score:end -->$/   { skip = 0; next }
skip { next }
!marked && !done && /^## Gaps, ranked[ \t]*$/ { emit(); print "" }
{ print }
END {
	if (!done) {
		print ""
		emit()
	}
}
' "$1" > "$tmp"

cat "$tmp" > "$1"
