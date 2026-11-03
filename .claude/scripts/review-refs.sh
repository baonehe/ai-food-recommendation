#!/bin/sh
set -eu

[ $# -ge 2 ] || { echo "usage: review-refs.sh <project-dir> <domain> [domain...]" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SKILLS="$CLAUDE_DIR/skills/requesting-code-review/review-domains"
REGISTRY="$SKILLS/registry.md"
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
shift

rows=$(sh "$CLAUDE_DIR/scripts/kb-status.sh" "$PROJECT")

page_state() {
	if   [ ! -f "$1" ];             then echo missing
	elif grep -q 'kb:n-a' "$1";     then echo na
	elif grep -q 'kb:unfilled' "$1"; then echo empty
	else                                 echo filled
	fi
}

for domain in "$@"; do
	file=""
	for f in "$SKILLS"/*.md; do
		[ "$(basename -- "$f")" = "registry.md" ] && continue
		if [ "$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -n 1)" = "$domain" ]; then
			file=$f
			break
		fi
	done
	if [ -z "$file" ] || ! grep -q "| $domain " "$REGISTRY"; then
		echo "✗ not a registered review domain: $domain" >&2
		exit 2
	fi

	refs=$(sed -n 's/^knowledge-refs:[[:space:]]*//p' "$file" | head -n 1)
	for ref in $refs; do
		ref=${ref%/}
		hits=$(printf '%s\n' "$rows" | awk -F'\t' -v r="$ref" \
			'$3 == r || index($3, r "/") == 1')
		if [ -n "$hits" ]; then
			printf '%s\n' "$hits" | awk -F'\t' -v OFS='\t' -v d="$domain" \
				'$2 == "missing" || $2 == "empty" { print d, $2, $3 }'
			continue
		fi
		case "$ref" in
		*.md)
			state=$(page_state "$KB/$ref")
			case "$state" in
			missing|empty) printf '%s\t%s\t%s\n' "$domain" "$state" "$ref" ;;
			esac
			;;
		*)
			entries=$(find "$KB/$ref" -maxdepth 1 -type f -name '*.md' 2>/dev/null | sort)
			if [ -z "$entries" ]; then
				printf '%s\tmissing\t%s/\n' "$domain" "$ref"
				continue
			fi
			printf '%s\n' "$entries" | while IFS= read -r e; do
				if [ "$(page_state "$e")" = empty ]; then
					printf '%s\tempty\t%s\n' "$domain" "${e#"$KB"/}"
				fi
			done
			;;
		esac
	done
done
