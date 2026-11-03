#!/bin/sh
set -eu

[ $# -ge 1 ] || { echo "usage: kb-status.sh <project-dir> [--gate]" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/templates/knowledge-base-skeleton"
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
MODE=${2:-list}

# Only a heading the page has is checked, so a page may leave out a skeleton
# heading it has no use for.
empty_sections() {
	awk '
		FNR == 1 { file++; sec = ""; incomment = 0 }
		file == 1 && sec != "" && /kb:optional/ { optional[sec] = 1 }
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
			gsub(/^[ \t]+|[ \t]+$/, "", line)
		}
		line ~ /^## / {
			sec = line
			if (file == 1 && !(sec in defined)) { defined[sec] = 1; order[++n] = sec }
			if (file == 2) present[sec] = 1
			next
		}
		sec == "" || line == "" { next }
		file == 1 { tpl[sec SUBSEP line] = 1; next }
		!(sec in defined) || ((sec SUBSEP line) in tpl) { next }
		line ~ /\{\{/ || tolower(line) ~ /^(todo|tbd|fixme|\.\.\.|…)$/ { next }
		{ answered[sec] = 1 }
		END {
			shown = 0
			for (k = 1; k <= n; k++) {
				if (!(order[k] in present)) continue
				shown = 1
				if (!(order[k] in answered) && !(order[k] in optional)) print order[k]
			}
			if (n > 0 && !shown) print "(no ## heading from the skeleton)"
		}
	' "$1" "$2"
}

emit_rows() {
	find "$TPL" -type f -name '*.md' | sort | while IFS= read -r tplfile; do
		rel=${tplfile#"$TPL"/}
		tier=$(sed -n '2,/^---$/s/^tier:[[:space:]]*//p' "$tplfile" | head -n 1)
		[ -n "$tier" ] || tier=later
		# `na` is checked first, because n/a is the stronger claim. A required file
		# marked n/a still fails the gate, or n/a would be a back door around it.
		if [ ! -f "$KB/$rel" ]; then
			state=missing
		elif grep -q 'kb:n-a' "$KB/$rel"; then
			state=na
		elif grep -q 'kb:unfilled' "$KB/$rel"; then
			state=empty
		elif [ "$tier" = required ] \
			&& [ -n "$(empty_sections "$tplfile" "$KB/$rel")" ]; then
			state=empty
		else
			state=filled
		fi
		printf '%s\t%s\t%s\n' "$tier" "$state" "$rel"
	done
}

if [ "$MODE" != "--gate" ]; then
	emit_rows
	exit 0
fi

rows=$(emit_rows)
blocked=$(printf '%s\n' "$rows" | awk -F'\t' '$1=="required" && $2!="filled"{print $3}')
total=$(printf '%s\n' "$rows" | awk -F'\t' '$1=="required"' | wc -l | tr -d ' ')
done_n=$(printf '%s\n' "$rows" | awk -F'\t' '$1=="required" && $2=="filled"' | wc -l | tr -d ' ')

[ -z "$blocked" ] && exit 0

echo "✗ Blocked: the knowledge base is not ready."
echo
printf '%s required file(s) still unfilled:\n' "$(printf '%s\n' "$blocked" | wc -l | tr -d ' ')"
printf '%s\n' "$blocked" | while IFS= read -r rel; do
	section=$(printf '%s\n' "$rel" | cut -d/ -f1 | sed 's/\.md$//' | tr 'A-Z' 'a-z')
	printf '  ✗ %-34s → /b-knowledge %s\n' "$rel" "$section"
	if [ -f "$KB/$rel" ] && ! grep -q -e 'kb:unfilled' -e 'kb:n-a' "$KB/$rel"; then
		empty_sections "$TPL/$rel" "$KB/$rel" | sed 's/^/      empty: /'
	fi
done
echo
echo "Why this is blocked: without these, /b-plan guesses at the architecture"
echo "and /b-review has no standard to compare against."
echo
printf 'Progress: %s/%s required files.\n' "$done_n" "$total"
exit 1
