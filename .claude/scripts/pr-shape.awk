{
	line = strip_html_comments($0)
	if (html_comment_skip) next
}
in_fence(line) { next }
line ~ /^## / {
	sub(/^## +/, "", line)
	sub(/[ \t]+$/, "", line)
	if (line != "") print line
}
