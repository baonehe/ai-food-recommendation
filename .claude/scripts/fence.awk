# Fenced code blocks, the CommonMark way. A fence opens on a run of three
# or more backticks or tildes, and closes only on a run of the same
# character at least as long, with nothing else on the line. A shorter or
# different run inside is content: that is how a ```` block shows a ```
# block. Toggling on every ``` run instead turns the inner block inside
# out, and its code gets read as prose.
#
# Load it next to the script that needs it:
#
#   awk -f fence.awk -f layout-check.awk file.md
#
# in_fence(line) is 1 when the line opens, closes, or sits inside a fence,
# and 0 when it is ordinary Markdown. Call it once per line, in order.

function fence_run(line,   s) {
	s = line
	sub(/^[[:space:]]*/, "", s)
	if (match(s, /^`+/) && RLENGTH >= 3) return substr(s, 1, RLENGTH)
	if (match(s, /^~+/) && RLENGTH >= 3) return substr(s, 1, RLENGTH)
	return ""
}

function in_fence(line,   run, rest) {
	run = fence_run(line)
	if (!fence_open) {
		if (run == "") return 0
		fence_open = 1
		fence_char = substr(run, 1, 1)
		fence_len = length(run)
		return 1
	}
	if (run != "" && substr(run, 1, 1) == fence_char && length(run) >= fence_len) {
		rest = line
		sub(/^[[:space:]]*[`~]+/, "", rest)
		if (rest ~ /^[[:space:]]*$/) fence_open = 0
	}
	return 1
}
