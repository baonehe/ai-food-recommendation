function strip_html_comments(line,   i, j, rest) {
	html_comment_skip = 0
	if (html_comment_open) {
		if ((i = index(line, "-->")) == 0) {
			html_comment_skip = 1
			return ""
		}
		line = substr(line, i + 3)
		html_comment_open = 0
	}
	while ((i = index(line, "<!--")) > 0) {
		rest = substr(line, i + 4)
		if ((j = index(rest, "-->")) > 0) {
			line = substr(line, 1, i - 1) substr(rest, j + 3)
		} else {
			line = substr(line, 1, i - 1)
			html_comment_open = 1
		}
	}
	return line
}

html_comment_filter {
	line = strip_html_comments($0)
	if (!html_comment_skip) print line
	next
}
