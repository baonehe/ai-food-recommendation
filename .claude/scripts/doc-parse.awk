# Read one part of a task document, for the gate scripts. Load it next to
# the script that needs it:
#
#   awk -v part=status -f doc-parse.awk plan.md
#   awk -v part=field -v name=Kind -f doc-parse.awk plan.md
#   awk -v part=section -v name="Blast radius" -f doc-parse.awk plan.md
#
# status   The Document Status: the first non-blank line after the H1, per
#          .claude/rules/components.md, printed without its "> ", such as
#          `[!SUCCESS] Approved`. Only that line counts: a callout further
#          down, such as a quoted example, is not the status. Prints nothing
#          when the H1 or the callout there is missing, so callers fail
#          closed.
# field    The value of one header field, written Name `value`, from the
#          callout under the H1. Prints nothing when it is absent.
# section  The text under one ## heading, with HTML comments and blank
#          lines left out, so a section that holds only the template's own
#          comment prints nothing.
part == "status" {
	if (!h1) { if (/^#[ \t]/) h1 = 1; next }
	if (/^[ \t]*$/) next
	line = $0
	sub(/[ \t]+$/, "", line)
	if (line ~ /^> \[![A-Za-z]+\]/) { sub(/^> /, "", line); print line }
	exit
}

part == "field" {
	if (!h1) { if (/^#[ \t]/) h1 = 1; next }
	if (/^[ \t]*$/ && !seen) next
	if (!/^>/) exit
	seen = 1
	if ((i = index($0, name " `")) == 0) next
	rest = substr($0, i + length(name) + 2)
	if ((j = index(rest, "`")) == 0) next
	print substr(rest, 1, j - 1)
	exit
}

part == "section" {
	line = $0
	out = ""
	while (length(line)) {
		if (incomment) {
			if ((i = index(line, "-->")) == 0) { line = ""; break }
			line = substr(line, i + 3)
			incomment = 0
		} else if ((i = index(line, "<!--")) > 0) {
			out = out substr(line, 1, i - 1)
			line = substr(line, i + 4)
			incomment = 1
		} else {
			out = out line
			line = ""
		}
	}
	if (out ~ /^#+[ \t]/) {
		sub(/[ \t]+$/, "", out)
		inside = (out == "## " name)
		next
	}
	if (inside && out ~ /[^ \t]/) print out
}
