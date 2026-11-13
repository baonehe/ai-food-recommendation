#!/bin/sh
set -eu

usage="usage: md-page.sh <file.md> <page.html>"
[ $# -eq 2 ] || { echo "$usage" >&2; exit 2; }
IN=$1
OUT=$2
[ -f "$IN" ] || { echo "md-page: no such file: $IN" >&2; exit 2; }
case "$IN" in
*.md|*.markdown) ;;
*) echo "md-page: input must be a Markdown file: $IN" >&2; exit 2 ;;
esac
case "$OUT" in
*.html) ;;
*) echo "md-page: output must end in .html: $OUT" >&2; exit 2 ;;
esac
case "/$OUT" in
*/.claude/*) echo "md-page: refusing to write inside .claude/, which an upgrade replaces: $OUT" >&2; exit 2 ;;
esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ASSETS="$SCRIPTS/../skills/baozi-html-page/assets/md-page"
TEMPLATE="$ASSETS/template.html"
FONTS="$ASSETS/nunito-sans.css"
PRISM="$ASSETS/prism.min.js"
WORDMARK="$ASSETS/wordmark.svg"
BEACH="$ASSETS/beach.svg"
for f in "$TEMPLATE" "$FONTS" "$PRISM" "$WORDMARK" "$BEACH"; do
	[ -f "$f" ] || { echo "md-page: asset missing: $f" >&2; exit 1; }
done

OUTDIR=$(dirname -- "$OUT")
[ -d "$OUTDIR" ] || { echo "md-page: no such folder: $OUTDIR" >&2; exit 2; }

TMP=$(mktemp)
WORK=$(mktemp -d)
trap 'rm -f "$TMP"; rm -rf "$WORK"' EXIT INT TERM

SRC=$IN
if grep -Eq '^[[:space:]]*(```+|~~~+)[[:space:]]*mermaid[[:space:]]*$' "$IN"; then
	render=0
	sh "$SCRIPTS/agentic-mermaid-check.sh" > /dev/null 2>&1 && render=1
	MD_RENDER="$SCRIPTS/agentic-mermaid-render.sh" MD_WORK="$WORK" awk -v render="$render" '
		function flush(   cmd, svg, line, ok) {
			n++
			mmd = ENVIRON["MD_WORK"] "/d" n ".mmd"
			svg = ENVIRON["MD_WORK"] "/d" n ".svg"
			printf "%s", body > mmd
			close(mmd)
			ok = 0
			if (render) {
				cmd = "sh \"$MD_RENDER\" \"$MD_WORK/d" n ".mmd\" \"$MD_WORK/d" n ".svg\" >/dev/null 2>&1"
				ok = (system(cmd) == 0)
			}
			if (ok && (getline line < svg) > 0) {
				print indent fence "svg"
				do {
					if (line ~ /^[ \t]*<\?xml/ || line ~ /^[ \t]*<!DOCTYPE/) continue
					print line
				} while ((getline line < svg) > 0)
				close(svg)
				print indent fence
			} else {
				kept++
				printf "%s%s", open, raw
				print close_line
			}
		}
		!infence && match($0, /^[ \t]*(```+|~~~+)[ \t]*mermaid[ \t]*$/) {
			open = $0 "\n"
			indent = $0; sub(/[^ \t].*$/, "", indent)
			fence = substr($0, length(indent) + 1); sub(/[ \t]*mermaid[ \t]*$/, "", fence)
			infence = 1; body = ""; raw = ""; close_line = ""
			next
		}
		infence {
			t = $0; sub(/^[ \t]+/, "", t)
			if (index(t, fence) == 1) { close_line = $0; infence = 0; flush(); next }
			body = body $0 "\n"; raw = raw $0 "\n"
			next
		}
		{ print }
		END {
			if (infence) { kept++; printf "%s%s", open, raw }
			if (kept) printf "md-page: %d mermaid diagram(s) stay as code, because agentic-mermaid could not render them\n", kept > "/dev/stderr"
		}
	' "$IN" > "$WORK/page.md"
	SRC="$WORK/page.md"
fi

title=$(awk '
	NR == 1 && /^---[[:space:]]*$/ { fm = 1; next }
	fm && /^---[[:space:]]*$/ { fm = 0; next }
	fm && /^title:/ { sub(/^title:[[:space:]]*/, ""); gsub(/^["\047]|["\047]$/, ""); print; exit }
	!fm && /^#[[:space:]]+/ { sub(/^#[[:space:]]+/, ""); print; exit }
' "$IN" | sed 's/[`*]//g')
[ -n "$title" ] || title=$(basename -- "${IN%.*}")

html_escape() { printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'; }

base64 < "$SRC" | tr -d '\n' > "$TMP"

MD_TITLE=$(html_escape "$title") \
MD_SOURCE=$(html_escape "$IN") \
MD_GENERATED=$(date '+%Y-%m-%d %H:%M') \
MD_BEACH="data:image/svg+xml;base64,$(base64 < "$BEACH" | tr -d '\n')" \
awk -v b64="$TMP" -v fonts="$FONTS" -v prism="$PRISM" -v wordmark="$WORDMARK" '
	function rep(s, key, val,   i) {
		while ((i = index(s, key)) > 0) s = substr(s, 1, i - 1) val substr(s, i + length(key))
		return s
	}
	$0 == "{{FONTS}}" {
		while ((getline line < fonts) > 0) print line
		close(fonts)
		next
	}
	$0 == "{{WORDMARK}}" {
		while ((getline line < wordmark) > 0) print line
		close(wordmark)
		next
	}
	$0 == "{{PRISM}}" {
		while ((getline line < prism) > 0) print line
		close(prism)
		next
	}
	{
		line = rep($0, "{{TITLE}}", ENVIRON["MD_TITLE"])
		line = rep(line, "{{SOURCE}}", ENVIRON["MD_SOURCE"])
		line = rep(line, "{{GENERATED}}", ENVIRON["MD_GENERATED"])
		line = rep(line, "{{BEACH}}", ENVIRON["MD_BEACH"])
		if ((i = index(line, "{{MARKDOWN}}")) > 0) {
			printf "%s", substr(line, 1, i - 1)
			while ((getline chunk < b64) > 0) printf "%s", chunk
			close(b64)
			print substr(line, i + length("{{MARKDOWN}}"))
			next
		}
		print line
	}
' "$TEMPLATE" > "$OUT"

echo "$OUT"
