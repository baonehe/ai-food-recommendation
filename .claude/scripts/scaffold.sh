#!/bin/sh
set -eu

usage="usage: scaffold.sh <project-dir> [--add-sections|--retire-sections] [rel...]"
[ $# -ge 1 ] || { echo "$usage" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/templates/knowledge-base-skeleton"
[ -d "$TPL" ] || { echo "✗ template tree missing: $TPL" >&2; exit 1; }

[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 1; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
DATE=$(date +%F)
shift

ADD=0
RETIRE=0
case "${1:-}" in
--add-sections) ADD=1 ;;
--retire-sections) RETIRE=1 ;;
esac
if [ "$ADD" -eq 1 ] || [ "$RETIRE" -eq 1 ]; then
	shift
	[ $# -ge 1 ] || { echo "$usage" >&2; exit 2; }
fi

# The frontmatter stripper would silently truncate a template whose first line
# is not `---`, so every template is checked before anything is written.
bad=$(find "$TPL" -type f -name '*.md' | sort | while IFS= read -r tplfile; do
	[ "$(head -n 1 "$tplfile")" = "---" ] || printf '%s\n' "${tplfile#"$TPL"/}"
done)
if [ -n "$bad" ]; then
	echo "✗ template(s) missing 'tier:' frontmatter:" >&2
	printf '  %s\n' $bad >&2
	exit 1
fi

if [ $# -eq 0 ]; then
	wanted=$(find "$TPL" -type f -name '*.md' | sort | while IFS= read -r tplfile; do
		tier=$(sed -n '2,/^---$/s/^tier:[[:space:]]*//p' "$tplfile" | head -n 1)
		[ "$tier" = "required" ] && printf '%s\n' "${tplfile#"$TPL"/}"
	done)
else
	for rel in "$@"; do
		case "$rel" in /*|..|../*|*/../*|*/..) echo "✗ invalid template path: $rel" >&2; exit 2 ;; esac
		[ -f "$TPL/$rel" ] || { echo "✗ no such template: $rel" >&2; exit 1; }
	done
	wanted=$(printf '%s\n' "$@")
fi

# A template placeholder that reaches a project unsubstituted is worse than no
# field at all, so the {{DATE}} stamp must not be skipped.
body() {
	sed '1{/^---$/!q}; 1,/^---$/d' "$TPL/$1" | sed '1{/^$/d}' \
		| sed "s|{{DATE}}|$DATE|g"
}

TAB=$(printf '\t')

retired() {
	awk '
		NR == 1 && $0 == "---" { fm = 1; next }
		!fm || $0 == "---" { exit }
		/^retired:/ { r = 1; next }
		r && /^[^ ]/ { r = 0 }
		r && /^  - old: / {
			if (old != "") print old "\t" new
			old = $0; sub(/^  - old: */, "", old); gsub(/^"|"$/, "", old); new = ""
			next
		}
		r && /^    new: / { new = $0; sub(/^    new: */, "", new); gsub(/^"|"$/, "", new) }
		END { if (old != "") print old "\t" new }
	' "$TPL/$1"
}

missing_sections() {
	grep '^## ' "$TPL/$1" | while IFS= read -r heading; do
		grep -qxF -- "$heading" "$KB/$1" && continue
		retired "$1" | while IFS="$TAB" read -r old new; do
			[ "$new" = "$heading" ] && grep -qxF -- "$old" "$KB/$1" && echo renamed
		done | grep -q renamed && continue
		printf '%s\n' "$heading"
	done
}

section_empty() {
	HEADING=$2 awk '
		$0 == ENVIRON["HEADING"] { on = 1; next }
		on && /^## / { exit }
		!on { next }
		{
			line = $0
			if (incomment) {
				if ((i = index(line, "-->")) == 0) next
				line = substr(line, i + 3); incomment = 0
			}
			while ((i = index(line, "<!--")) > 0) {
				rest = substr(line, i + 4)
				if ((j = index(rest, "-->")) > 0) line = substr(line, 1, i - 1) substr(rest, j + 3)
				else { line = substr(line, 1, i - 1); incomment = 1 }
			}
			gsub(/^[ \t]+|[ \t]+$/, "", line)
			if (line == "") { table = 0; next }
			if (line ~ /^\|/) {
				if (!table) { table = 1; next }
				if (line ~ /^\|[ :|-]+$/) next
			}
			found = 1; exit
		}
		END { exit found }
	' "$1"
}

if [ "$RETIRE" -eq 1 ]; then
	for rel in "$@"; do
		[ -f "$KB/$rel" ] || { echo "✗ not created yet: knowledge-base/$rel" >&2; exit 1; }
	done
	for rel in "$@"; do
		dest="$KB/$rel"
		grep -q 'kb:n-a' "$dest" && continue
		changed=0
		# A here-document, so `changed` survives the loop.
		while IFS="$TAB" read -r old new; do
			[ -n "$old" ] || continue
			grep -qxF -- "$old" "$dest" || continue
			tmp=$(mktemp)
			if section_empty "$dest" "$old"; then
				OLD=$old awk '
					$0 == ENVIRON["OLD"] { skip = 1; next }
					skip && /^## / { skip = 0 }
					!skip { print }
				' "$dest" > "$tmp"
				echo "- knowledge-base/$rel  removed $old"
			elif [ -n "$new" ] && ! grep -qxF -- "$new" "$dest"; then
				OLD=$old NEW=$new awk '
					$0 == ENVIRON["OLD"] { print ENVIRON["NEW"]; next }
					{ print }
				' "$dest" > "$tmp"
				echo "> knowledge-base/$rel  $old renamed to $new"
			else
				rm -f "$tmp"
				echo "! knowledge-base/$rel  $old holds answers no current heading takes. Kept for /baozi-knowledge to move or delete with the user"
				continue
			fi
			cat "$tmp" > "$dest"
			rm -f "$tmp"
			changed=1
		done <<RETIRED
$(retired "$rel")
RETIRED
		[ "$changed" -eq 1 ] || continue
		# Written back through cat, so the file keeps its mode.
		tmp=$(mktemp)
		awk '
			/^$/ { blank = blank "\n"; next }
			{ printf "%s", blank; blank = ""; print }
		' "$dest" | sed "/^Created: /s/Updated: [0-9][0-9-]*/Updated: $DATE/" > "$tmp"
		cat "$tmp" > "$dest"
		rm -f "$tmp"
	done
	echo "✓ retired sections updated"
	exit 0
fi

if [ "$ADD" -eq 1 ]; then
	# Check every page before writing to any, so a bad argument leaves the
	# knowledge base exactly as it was.
	for rel in "$@"; do
		[ -f "$KB/$rel" ] || { echo "✗ not created yet: knowledge-base/$rel" >&2; exit 1; }
	done
	for rel in "$@"; do
		dest="$KB/$rel"
		grep -q 'kb:n-a' "$dest" && continue
		missing=$(missing_sections "$rel")
		[ -n "$missing" ] || continue
		# A file whose last line has no newline would glue the first heading
		# onto it.
		[ -z "$(tail -c 1 "$dest")" ] || printf '\n' >> "$dest"
		printf '%s\n' "$missing" | while IFS= read -r heading; do
			printf '\n' >> "$dest"
			body "$rel" | HEADING=$heading awk '
				$0 == ENVIRON["HEADING"] { on = 1; print; next }
				on && /^## / { exit }
				on && /^$/ { blank = blank "\n"; next }
				on { printf "%s", blank; blank = ""; print }
			' >> "$dest"
			echo "+ knowledge-base/$rel  $heading"
		done
		# Rewrite through a temp file, then copy back, so the file keeps its
		# own mode.
		tmp=$(mktemp)
		sed "/^Created: /s/Updated: [0-9][0-9-]*/Updated: $DATE/" "$dest" > "$tmp"
		cat "$tmp" > "$dest"
		rm -f "$tmp"
	done
	echo "✓ sections added"
	exit 0
fi

printf '%s\n' "$wanted" | while IFS= read -r rel; do
	[ -n "$rel" ] || continue
	dest="$KB/$rel"
	if [ -e "$dest" ]; then
		grep -q 'kb:n-a' "$dest" && continue
		retired "$rel" | while IFS="$TAB" read -r old new; do
			grep -qxF -- "$old" "$dest" || continue
			if [ -n "$new" ]; then
				echo "- knowledge-base/$rel  retired $old, becomes $new"
			else
				echo "- knowledge-base/$rel  retired $old"
			fi
		done
		missing_sections "$rel" | while IFS= read -r heading; do
			echo "~ knowledge-base/$rel  missing $heading"
		done
		continue
	fi
	mkdir -p "$(dirname -- "$dest")"
	body "$rel" > "$dest"
	echo "+ knowledge-base/$rel"
done

echo "✓ scaffold complete"
