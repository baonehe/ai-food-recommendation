#!/bin/sh
set -eu

usage() {
	echo "usage: kb-status.sh <project-dir> [--gate [--needs <kb-relative-file>]...]" >&2
	exit 2
}

[ $# -ge 1 ] || usage

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/templates/knowledge-base-skeleton"
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
MODE=list
NEEDS=""
shift
if [ $# -gt 0 ]; then
	[ "$1" = --gate ] || usage
	MODE=--gate
	shift
fi
while [ $# -gt 0 ]; do
	[ "$1" = --needs ] && [ $# -ge 2 ] || usage
	case "$2" in
	''|/*|*[!A-Za-z0-9_./-]*|../*|*/../*|*/..|./*|*/./*|*/.|*//*) usage ;;
	*.md) ;;
	*) usage ;;
	esac
	if ! printf '%s\n' "$NEEDS" | grep -qxF -- "$2"; then
		NEEDS="${NEEDS}${NEEDS:+
}$2"
	fi
	shift 2
done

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

page_state() {
	if [ ! -f "$KB/$1" ]; then
		echo missing
	elif grep -q 'kb:n-a' "$KB/$1"; then
		echo na
	elif grep -q 'kb:unfilled' "$KB/$1"; then
		echo empty
	elif { [ "$2" = required ] || [ "${3:-0}" = 1 ]; } \
		&& [ -f "$TPL/$1" ] && [ -n "$(empty_sections "$TPL/$1" "$KB/$1")" ]; then
		echo empty
	elif [ "${3:-0}" = 1 ] && ! awk -v html_comment_filter=1 \
		-f "$CLAUDE_DIR/scripts/html-comment.awk" "$KB/$1" | awk '
		NR == 1 && /^---$/ { front = 1; next }
		front { if (/^---$/) front = 0; next }
		{
			gsub(/^[ \t]+|[ \t]+$/, "")
			if ($0 == "" || /^#/ || /^>/ || /\{\{/ || /^(Created:|Verified against code:)/) next
			if (tolower($0) ~ /^(todo|tbd|fixme|\.\.\.|…)$/) next
			found = 1
		}
		END { exit !found }
	'; then
		echo empty
	else
		echo filled
	fi
}

emit_rows() {
	find "$TPL" -type f -name '*.md' | sort | while IFS= read -r tplfile; do
		rel=${tplfile#"$TPL"/}
		tier=$(sed -n '2,/^---$/s/^tier:[[:space:]]*//p' "$tplfile" | head -n 1)
		[ -n "$tier" ] || tier=later
		state=$(page_state "$rel" "$tier")
		printf '%s\t%s\t%s\n' "$tier" "$state" "$rel"
	done
}

if [ "$MODE" != "--gate" ]; then
	emit_rows
	exit 0
fi

rows=$(emit_rows)
blocked=$(printf '%s\n' "$NEEDS" | while IFS= read -r rel; do
	[ -n "$rel" ] || continue
	tier=$(printf '%s\n' "$rows" | awk -F'\t' -v rel="$rel" '$3 == rel { print $1 }')
	state=$(page_state "$rel" "${tier:-later}" 1)
	[ "$state" = filled ] || printf '%s\t%s\n' "$state" "$rel"
done)
warnings=$(printf '%s\n' "$rows" | awk -F'\t' -v needs="$NEEDS" '
	BEGIN { n = split(needs, paths, "\n"); for (i = 1; i <= n; i++) selected[paths[i]] = 1 }
	$1 == "required" && $2 != "filled" && !($3 in selected) { print $2 "\t" $3 }
')
total=$(printf '%s\n' "$rows" | awk -F'\t' '$1=="required"' | wc -l | tr -d ' ')
done_n=$(printf '%s\n' "$rows" | awk -F'\t' '$1=="required" && $2=="filled"' | wc -l | tr -d ' ')

show_pages() {
	tab=$(printf '\t')
	while IFS="$tab" read -r state rel; do
		[ -n "$rel" ] || continue
		section=$(printf '%s\n' "$rel" | cut -d/ -f1 | sed 's/\.md$//' | tr 'A-Z' 'a-z')
		name=${rel##*/}
		name=${name%.md}
		case "$section" in
		modules) section="module $name" ;;
		decisions) section="decision $name" ;;
		domain|data-model|features|guards)
			case "$section" in features) section=feature ;; guards) section=guard ;; esac
			section="$section $name"
			;;
		api) section="api ${rel#api/}"; section=$(printf '%s' "${section%.md}" | tr / ' ') ;;
		esac
		printf '  %s %-34s (%s) → /baozi-knowledge %s\n' "$1" "$rel" "$state" "$section"
		if [ -f "$TPL/$rel" ] && [ -f "$KB/$rel" ] \
			&& ! grep -q -e 'kb:unfilled' -e 'kb:n-a' "$KB/$rel"; then
			empty_sections "$TPL/$rel" "$KB/$rel" | sed 's/^/      empty: /'
		fi
	done
}

if [ -n "$blocked" ]; then
	echo "✗ Blocked: the knowledge base is not ready."
	echo
	echo "Pages named by --needs are unfilled:"
	printf '%s\n' "$blocked" | show_pages '✗'
	echo
	echo "Why this is blocked: this task needs answers from these pages."
	echo
fi
if [ -n "$warnings" ]; then
	echo "Warning: knowledge-base pages outside this task are unfilled."
	printf '%s\n' "$warnings" | show_pages '!'
	echo
fi
printf 'Progress: %s/%s required files.\n' "$done_n" "$total"
[ -z "$blocked" ]
