# Parse a task's review.md into tab-separated records, for review-gate.sh,
# review-counts.sh, review-html.sh, and review-delta.sh. Load it after
# html-comment.awk:
#
#   awk -f html-comment.awk -f review-parse.awk review.md
#
# HTML comments are removed first, so an example finding inside the
# template's own comments is never read as a finding.
#
#   SKILLS                     the header has a Skills field
#   DOMAIN<TAB>name            one per domain it lists, `none` left out
#   REVIEWER<TAB>name          the header's Reviewer field, maybe empty
#   ROUND<TAB>n                the header's Round field, maybe empty
#   COMMIT<TAB>sha             the header's Commit field, maybe empty
#   TREE<TAB>sha               the header's Tree field, maybe empty or absent
#   UPDATED<TAB>date           the header's Updated field, maybe empty
#   OK<TAB>sec<TAB>domain<TAB>ticked<TAB>fp<TAB>text<TAB>raised
#   BAD<TAB>sec<TAB>line       a finding in any other form, or a non-list line
#   STD<TAB>line               a non-blank line under Standards not recorded
#   NCK<TAB>line               a non-blank line under Not checked
#   ROLLOUT<TAB>line           a non-blank line under Rollout review
#
# A severity section starts at an ATX or setext heading whose text contains
# 🔴, 🟡, or 🟢, or is the template's own words without the emoji: Blocking,
# Should fix, Suggestion. sec is that emoji. Only a heading of the same level
# or higher ends the section, so a finding under a deeper subheading still
# counts. Inside a section, every non-blank line must be a list item: prose,
# a table row, or a quote there is BAD, so a finding cannot hide by being
# written in another shape. A comment still open at the end of the file is
# BAD too, because it could hide a finding.
#
# A finding is any bullet or ordered-list line in a severity section.
# Indentation does not hide one: an indented item that starts with a
# checkbox or a (domain) is a finding like any other. Only an indented item
# with neither, a note under the finding above it, is not evaluated on its
# own. A finding must read
#
#   - [ ] (domain) path:line: finding        [x] or [X] once resolved
#
# with any list marker. Anything else, a plain bullet or an empty checkbox
# included, is BAD. ticked is 1 for [x] or [X]. fp is 1 when the finding
# ends in `· false positive: <reason>`, the mark /baozi-fix-review
# puts on a finding the user rejected. The marker with no reason is BAD.
#
# With -v source=1, each OK also emits SOURCE, the physical line number,
# grade, ticked flag, raised round, and original line, separated by tabs.
#
# The file is read whole first, because a setext heading is only known
# from the line after it.
#
# NOTE: uses `#+` and `[ \t]+`/`[ \t]*`, never `{n,m}` interval syntax.
# mawk silently ignores interval bounds, which would make this look correct
# while failing open.
{
	line = strip_html_comments($0)
	if (html_comment_skip) next
	L[++n] = line
	if (source) { source_line[n] = NR; source_text[n] = $0 }
}

function heading(text, level,    name, sec) {
	if      (text ~ /🔴/) sec = "🔴"
	else if (text ~ /🟡/) sec = "🟡"
	else if (text ~ /🟢/) sec = "🟢"
	else if (text ~ /Standards not recorded/) sec = "std"
	else if (text ~ /Not checked/) sec = "nck"
	else {
		name = tolower(text)
		gsub(/^[ \t]+|[ \t#]+$/, "", name)
		if      (name == "blocking") sec = "🔴"
		else if (name == "should fix") sec = "🟡"
		else if (name == "suggestion" || name == "suggestions") sec = "🟢"
		else if (name == "rollout review") sec = "rollout"
		else sec = ""
	}
	# A deeper heading with no severity of its own stays in the section.
	if (sec == "" && section != "" && level > seclevel) return
	section = sec
	seclevel = level
}

function islist(s) { return s ~ /^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/ }

END {
	for (r = 1; r <= n; r++) {
		line = L[r]
		if (!skills && line ~ /Skills `[^`]*`/) {
			skills = 1
			print "SKILLS"
			value = line
			sub(/.*Skills `/, "", value)
			sub(/`.*/, "", value)
			gsub(/·|,/, " ", value)
			m = split(value, names, /[ \t]+/)
			for (k = 1; k <= m; k++)
				if (names[k] != "" && names[k] != "none") print "DOMAIN\t" names[k]
		}
		if (!reviewer && line ~ /Reviewer `[^`]*`/) {
			reviewer = 1
			value = line
			sub(/.*Reviewer `/, "", value)
			sub(/`.*/, "", value)
			gsub(/^[ \t]+|[ \t]+$/, "", value)
			print "REVIEWER\t" value
		}
		if (!round && line ~ /Round `[^`]*`/) {
			round = 1
			value = line
			sub(/.*Round `/, "", value)
			sub(/`.*/, "", value)
			gsub(/^[ \t]+|[ \t]+$/, "", value)
			print "ROUND\t" value
			if (value ~ /^[0-9]+$/) hdrround = value
		}
		if (!commit && line ~ /Commit `[^`]*`/) {
			commit = 1
			value = line
			sub(/.*Commit `/, "", value)
			sub(/`.*/, "", value)
			gsub(/^[ \t]+|[ \t]+$/, "", value)
			print "COMMIT\t" value
		}
		if (!tree && line ~ /Tree `[^`]*`/) {
			tree = 1
			value = line
			sub(/.*Tree `/, "", value)
			sub(/`.*/, "", value)
			gsub(/^[ \t]+|[ \t]+$/, "", value)
			print "TREE\t" value
		}
		if (!updated && line ~ /Updated `[^`]*`/) {
			updated = 1
			value = line
			sub(/.*Updated `/, "", value)
			sub(/`.*/, "", value)
			gsub(/^[ \t]+|[ \t]+$/, "", value)
			print "UPDATED\t" value
		}
		if (line ~ /^[[:space:]]*#+[[:space:]]/) {
			text = line
			sub(/^[[:space:]]*/, "", text)
			level = match(text, /[^#]/) - 1
			heading(substr(text, level + 1), level)
			continue
		}
		if (r < n && line ~ /[^ \t]/ && !islist(line) && line !~ /^[ \t]*>/ \
		    && L[r + 1] ~ /^[ \t]*(=+|-+)[ \t]*$/) {
			heading(line, (L[r + 1] ~ /=/) ? 1 : 2)
			r++
			continue
		}
		if (section == "std") { if (line ~ /[^ \t]/) print "STD\t" line; continue }
		if (section == "nck") { if (line ~ /[^ \t]/) print "NCK\t" line; continue }
		if (section == "rollout") { if (line ~ /[^ \t]/) print "ROLLOUT\t" line; continue }
		if (section == "") continue
		if (!islist(line)) {
			if (line ~ /[^ \t]/) print "BAD\t" section "\t" line
			continue
		}
		item = line
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", item)
		sub(/[ \t]+$/, "", item)
		if (line ~ /^[ \t]/ && item !~ /^[[(]/) continue
		if (item !~ /^\[[ xX]\][ \t]+\([a-z0-9_-]+\)[ \t]+[^ \t]+:[0-9]+(-[0-9]+)?:[ \t]+[^ \t]/ \
		    || item ~ /·[ \t]*false positive:[ \t]*$/) {
			print "BAD\t" section "\t" line
			continue
		}
		ticked = (item ~ /^\[[xX]\]/) ? 1 : 0
		fp = (item ~ /·[ \t]*false positive:[ \t]*[^ \t]/) ? 1 : 0
		sub(/^\[[ xX]\][ \t]+/, "", item)
		domain = item
		sub(/^\(/, "", domain)
		sub(/\).*/, "", domain)
		raised = hdrround == "" ? 1 : hdrround
		if (match(item, /·[ \t]*raised in round[ \t]+[0-9]+/)) {
			marker = substr(item, RSTART, RLENGTH)
			sub(/.*[ \t]/, "", marker)
			raised = marker
		}
		print "OK\t" section "\t" domain "\t" ticked "\t" fp "\t" item "\t" raised
		if (source) print "SOURCE\t" source_line[r] "\t" section "\t" ticked "\t" raised "\t" source_text[r]
	}
	if (html_comment_open) print "BAD\t" (section == "" ? "-" : section) "\t<!-- never closed"
}
