#!/bin/sh
set -eu

usage() {
	echo "usage: pr-shape.sh headings <project-dir> | pr-shape.sh type <kind>" >&2
	exit 2
}

[ $# -eq 2 ] || usage

default_headings() {
	printf '%s\n' Issue Solution Danger Deployment "Test Result"
}

template_of() {
	for f in .github/pull_request_template.md .github/PULL_REQUEST_TEMPLATE.md \
		pull_request_template.md .gitlab/merge_request_templates/Default.md; do
		[ -f "$1/$f" ] && { printf '%s\n' "$1/$f"; return 0; }
	done
	for f in "$1"/.gitlab/merge_request_templates/*.md; do
		[ -f "$f" ] && { printf '%s\n' "$f"; return 0; }
	done
	return 1
}

h2() {
	awk '
		{
			line = $0
			if (incomment) {
				if ((i = index(line, "-->")) == 0) next
				line = substr(line, i + 3)
				incomment = 0
			}
			while ((i = index(line, "<!--")) > 0) {
				rest = substr(line, i + 4)
				if ((j = index(rest, "-->")) > 0) {
					line = substr(line, 1, i - 1) substr(rest, j + 3)
				} else {
					line = substr(line, 1, i - 1)
					incomment = 1
				}
			}
		}
		line ~ /^(```|~~~)/ { fenced = !fenced; next }
		!fenced && line ~ /^## / {
			sub(/^## +/, "", line)
			sub(/[ \t]+$/, "", line)
			if (line != "") print line
		}
	' "$1"
}

case "$1" in
headings)
	[ -d "$2" ] || { echo "✗ $2 is not a directory" >&2; exit 2; }
	found=""
	if t=$(template_of "$2"); then
		found=$(h2 "$t")
	fi
	if [ -n "$found" ]; then
		printf '%s\n' "$found"
	else
		default_headings
	fi
	;;
type)
	case "$2" in
	feature | visual-parity) echo feat ;;
	fix | hotfix) echo fix ;;
	refactor) echo refactor ;;
	perf) echo perf ;;
	*) echo chore ;;
	esac
	;;
*)
	usage
	;;
esac
