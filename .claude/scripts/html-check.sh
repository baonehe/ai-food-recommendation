#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: html-check.sh [--max-bytes N] <file.html>...

Checks that each page opens offline and has the head a browser needs.
Prints "<file>: <id>: <message>" per problem.

  H1  a resource loaded from http:, https:, or // through src or href on
      script, link, img, or iframe, or through @import or url( in CSS
  H2  no <meta name="viewport">
  H3  no <title> with text in it
  H4  no <meta charset>
  H5  file larger than --max-bytes (default 2000000)

Exit 0 when nothing is printed, 1 when a problem is printed, 2 on a bad argument.
EOF
}

bad() {
	echo "html-check.sh: $1" >&2
	usage >&2
	exit 2
}

max=2000000
while [ $# -gt 0 ]; do
	case "$1" in
		--help)
			usage
			exit 0
			;;
		--max-bytes)
			[ $# -ge 2 ] || bad "--max-bytes needs a number"
			case "$2" in
				'' | *[!0-9]*) bad "--max-bytes needs a number, got '$2'" ;;
			esac
			max=$2
			shift 2
			;;
		--)
			shift
			break
			;;
		-*) bad "unknown option $1" ;;
		*) break ;;
	esac
done

[ $# -gt 0 ] || bad "no file given"
for f in "$@"; do
	[ -f "$f" ] || bad "no such file: $f"
done

status=0
for f in "$@"; do
	size=$(wc -c < "$f" | tr -d ' ')
	out=$(tr '\n\r\t' '   ' < "$f" | awk -v f="$f" '
		function net(v) { return v ~ /^["\x27 ]*(https?:|\/\/)/ }
		function report(id, msg) { print f ": " id ": " msg }
		function check_css(css,   rest, m) {
			rest = css
			while (match(rest, /@import[ ]*["\x27]?(https?:|\/\/)[^"\x27 ;)]*/)) {
				m = substr(rest, RSTART, RLENGTH)
				report("H1", "stylesheet import from the network: " m)
				rest = substr(rest, RSTART + RLENGTH)
			}
			rest = css
			while (match(rest, /url\([ ]*["\x27]?(https?:|\/\/)[^"\x27 )]*/)) {
				m = substr(rest, RSTART, RLENGTH)
				report("H1", "CSS url from the network: " m)
				rest = substr(rest, RSTART + RLENGTH)
			}
		}
		{ s = s $0 }
		END {
			s = tolower(s)
			rest = s
			while (match(rest, /<(script|link|img|iframe)([ \/][^>]*)?>/)) {
				tag = substr(rest, RSTART, RLENGTH)
				rest = substr(rest, RSTART + RLENGTH)
				probe = tag
				while (match(probe, /[ ](src|href)[ ]*=[ ]*["\x27]?[^ >"\x27]*/)) {
					attr = substr(probe, RSTART + 1, RLENGTH - 1)
					probe = substr(probe, RSTART + RLENGTH)
					val = attr
					sub(/^[a-z]+[ ]*=[ ]*/, "", val)
					if (net(val)) {
						gsub(/["\x27]/, "", val)
						tagname = tag
						sub(/^</, "", tagname)
						sub(/[ \/>].*$/, "", tagname)
						report("H1", "<" tagname "> loads " val)
					}
				}
			}
			rest = s
			while ((i = index(rest, "<style")) > 0) {
				rest = substr(rest, i)
				j = index(rest, ">")
				if (j == 0) break
				body = substr(rest, j + 1)
				k = index(body, "</style>")
				if (k == 0) { css = body; rest = "" } else { css = substr(body, 1, k - 1); rest = substr(body, k + 8) }
				check_css(css)
			}
			rest = s
			while (match(rest, /[ ]style[ ]*=[ ]*("[^"]*"|\x27[^\x27]*\x27)/)) {
				attrv = substr(rest, RSTART, RLENGTH)
				rest = substr(rest, RSTART + RLENGTH)
				check_css(attrv)
			}
			if (s !~ /<meta[^>]*name[ ]*=[ ]*["\x27]?viewport/) report("H2", "no <meta name=\"viewport\">")
			if (s !~ /<title[^>]*>[ ]*[^ <]/) report("H3", "no <title> with text in it")
			if (s !~ /<meta[^>]*charset/) report("H4", "no <meta charset>")
		}
	')
	if [ "$size" -gt "$max" ]; then
		out="${out:+$out
}$f: H5: $size bytes, over the limit of $max"
	fi
	if [ -n "$out" ]; then
		printf '%s\n' "$out"
		status=1
	fi
done
exit "$status"
