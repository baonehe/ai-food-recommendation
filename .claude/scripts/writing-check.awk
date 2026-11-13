# The machine-checkable rules of .claude/rules/writing.md, one Markdown file
# at a time. Load it after fence.awk, and pass the phrase table first:
#
#   awk -v pf=<phrases.tsv> -f fence.awk -f writing-check.awk <phrases.tsv> file.md
#
# <phrases.tsv> holds one "phrase<TAB>rule" per line, lower case. Prints
# file:line: rule N: what: text for each hit.

FILENAME == pf {
	split($0, cell, "\t")
	n++
	phrase[n] = cell[1]
	rule[n] = cell[2]
	next
}

# Frontmatter: its quoted values are the file's own prose, not a quotation.
FNR == 1 { front = ($0 == "---") ; if (front) next }
front && /^---$/ { front = 0; next }

# Code is not prose: fenced, or indented four spaces.
in_fence($0) || /^    / { quote = 0; next }

# A > [!QUOTE] block is verbatim by definition, and quoting is not writing.
/^>[[:space:]]*\[!QUOTE\]/ { quote = 1; next }
quote && /^>/ { next }
{ quote = 0 }

{
	line = $0
	gsub(/`[^`]*`/, "", line)
	# Quoting is not writing (writing.md, Scope).
	if (!front) gsub(/"[^"]*"/, "", line)

	# Each character as its UTF-8 bytes, matched with index(). A bracket
	# expression would not work: in a byte-oriented awk it is a set of
	# single bytes, and the dashes and curly quotes share their first two.
	if (index(line, "\342\200\224")) hit(13, "em dash")
	if (index(line, "\342\200\223")) hit(13, "en dash")
	if (index(line, "\342\200\230") || index(line, "\342\200\231") ||
		index(line, "\342\200\234") || index(line, "\342\200\235"))
		hit(19, "curly quote")

	# A leading list marker is not a dash, also inside a blockquote or callout.
	prose = line
	sub(/^( *>)* */, "", prose)
	sub(/^([-*]|[0-9]+\.) /, "", prose)
	if (prose ~ /[^ ] - [^ ]/) hit(13, "spaced hyphen used as a dash")

	low = tolower(line)
	for (i = 1; i <= n; i++)
		if (has(low, phrase[i])) hit(rule[i], "\"" phrase[i] "\"")
}

# Whether p occurs in s at a word start. A phrase of several words must also
# end at a word end; a single word may carry an inflection.
function has(s, p,   k, before, after) {
	while ((k = index(s, p)) > 0) {
		before = k > 1 ? substr(s, k - 1, 1) : ""
		after = substr(s, k + length(p), 1)
		if (before !~ /[a-z0-9]/ && (p !~ / / || after !~ /[a-z0-9]/))
			return 1
		s = substr(s, k + 1)
	}
	return 0
}

function hit(r, what) {
	printf "%s:%d: rule %s: %s: %s\n", FILENAME, FNR, r, what, $0
}
