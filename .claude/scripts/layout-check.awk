# The page layout limits of .claude/rules/markdown.md that a script can
# measure, one Markdown file at a time. Load it after fence.awk, under
# LC_ALL=C, and pass each numeric limit:
#
#   LC_ALL=C awk -v l1=100 -v l2=60 -v l3=4 -v l4=3 -v l5=80 \
#       -f fence.awk -f layout-check.awk file.md
#
# Prints file:line: L<n>: what for each finding.

function hit(line, id, what) { printf "%s:%d: %s: %s\n", FILENAME, line, id, what }

# Under LC_ALL=C each UTF-8 continuation byte is one of \200-\277, so
# dropping them leaves one byte per character.
function chars(s) { gsub(/[\200-\277]/, "", s); return length(s) }

# A table cell as the reader sees it: no backticks, no link targets.
function shown(s) {
	gsub(/`/, "", s)
	gsub(/\]\([^)]*\)/, "]", s)
	gsub(/^[ \t]+|[ \t]+$/, "", s)
	return s
}

# Words as the reader counts them. An inline code span is one word.
function words(s,   w) {
	gsub(/`[^`]*`/, "x", s)
	gsub(/\]\([^)]*\)/, "]", s)
	gsub(/^[ \t]+|[ \t]+$/, "", s)
	return (s == "") ? 0 : split(s, w, /[ \t]+/)
}

function codes(s) { return gsub(/`[^`]+`/, "", s) }

# A block is one paragraph or one list item, measured when it closes.
function open_block(text) {
	close_block()
	bstart = FNR; btext = text; bcodes = codes(text); blast = text; bwrap = 0
}

# A line that ends on a letter, a digit, or a comma stops mid-sentence, so
# the break after it is a hand wrap. One that ends a sentence, or a "Run:"
# line ending in code, is a break the writer meant.
function continue_block(text) {
	if (!bwrap && blast ~ /[A-Za-z0-9,\200-\377][ \t]*$/) bwrap = FNR
	btext = btext " " text; bcodes += codes(text); blast = text
}

function close_block(   n) {
	if (!bstart) return
	n = words(btext)
	if (n > l2 + 0) hit(bstart, "L2", n " words in one paragraph or list item, limit " l2)
	if (bcodes > l3 + 0) hit(bstart, "L3", bcodes " inline code spans in one paragraph or list item, limit " l3)
	if (bwrap) hit(bwrap, "L8", "line break in the middle of a sentence, which MPE renders as a visible break")
	bstart = 0
}

FNR == 1 { front = ($0 == "---"); if (front) next }
front { if ($0 == "---") front = 0; next }

# A callout's lines are measured as the text inside it.
{ line = $0; sub(/^>[ \t]?/, "", line) }

in_fence(line) { close_block(); next }

comment { if (index(line, "-->")) comment = 0; next }
line ~ /^[ \t]*<!--/ { close_block(); if (!index(line, "-->")) comment = 1; next }

line ~ /^[ \t]*$/ { close_block(); next }

# An abbreviation definition is data for the renderer, not prose.
/^\*\[[^]]+\]:/ { close_block(); next }

# Indented code, unless it continues a paragraph or list item.
line ~ /^    / && !bstart { next }

/^#+[ \t]/ {
	close_block()
	match($0, /^#+/); level = RLENGTH
	if (level >= 5) hit(FNR, "L6", "H" level " is deeper than H4")
	else if (prev && level > prev + 1) hit(FNR, "L6", "heading jumps from H" prev " to H" level)
	prev = level
	if (level == 1) after_h1 = 1
	if (level == 2 && !first_h2) first_h2 = FNR
	if ($0 ~ /^## Related[ \t]*$/) related = 1
	next
}

# The callout right under the H1 is the Document Status. A summary never is.
/^>[ \t]*\[![A-Za-z]+\]/ {
	close_block()
	type = $0
	sub(/^>[ \t]*\[!/, "", type); sub(/\].*$/, "", type)
	type = toupper(type)
	if (after_h1 && type != "SUMMARY") { after_h1 = 0; next }
	after_h1 = 0
	if (type == "SUMMARY" && !first_h2) summary = 1
	if (type != "DANGER" && type != "TODO" && ++ncall == l4 + 1)
		hit(FNR, "L4", "more than " l4 " callouts on one page")
	next
}

{ after_h1 = 0 }

line ~ /^[ \t]*(---+|\*\*\*+|___+)[ \t]*$/ { close_block(); next }

line ~ /^[ \t]*\|/ {
	close_block()
	if (line ~ /^[ \t]*\|[ \t:|-]*$/) next
	t = line
	gsub(/\\\|/, "", t)
	sub(/^[ \t]*\|/, "", t); sub(/\|[ \t]*$/, "", t)
	n = split(t, cell, /\|/); widest = 0
	for (i = 1; i <= n; i++) { c = chars(shown(cell[i])); if (c > widest) widest = c }
	if (widest > l1 + 0) hit(FNR, "L1", "table cell of " widest " characters, limit " l1)
	next
}

# A definition starts its own block, like a list item.
line ~ /^:[ \t]/ { t = line; sub(/^:[ \t]+/, "", t); open_block(t); next }

line ~ /^[ \t]*([-*+]|[0-9]+[.)])[ \t]/ {
	t = line
	sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", t)
	sub(/^\[[ xX]\][ \t]+/, "", t)
	open_block(t)
	next
}

{
	if (bstart) continue_block(line)
	else open_block(line)
}

END {
	close_block()
	if (FNR > l5 + 0 && !summary) hit(1, "L5", FNR " lines and no [!SUMMARY] before the first H2, limit " l5)
	if (!related && FILENAME !~ /(^|\/)(README|index)\.md$/) hit(FNR, "L7", "no ## Related section")
}
