#!/bin/sh
set -eu

usage() {
	echo "usage: kb-pointer-check.sh <project-dir>" >&2
	echo "       kb-pointer-check.sh --sources <page.md>" >&2
	echo "--sources prints each backticked path on a Source: line as its line, the path, and the file it names," >&2
	echo "tab-separated. The file is the path without a #anchor or :line suffix. kb-drift.sh reads it." >&2
	exit 2
}

sources() {
	awk '
		/^[[:space:]]*Source:/ {
			s = $0
			while (match(s, /`[^`]+`/)) {
				p = substr(s, RSTART + 1, RLENGTH - 2)
				t = p
				sub(/#.*$/, "", t)
				sub(/:[0-9]+([:-][0-9]+)*$/, "", t)
				print FNR "\t" p "\t" t
				s = substr(s, RSTART + RLENGTH)
			}
		}
	' "$1"
}

if [ "${1:-}" = --sources ]; then
	[ $# -eq 2 ] || usage
	[ -f "$2" ] || { echo "✗ not a file: $2" >&2; exit 2; }
	sources "$2"
	exit 0
fi

[ $# -eq 1 ] || usage
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
[ -d "$KB" ] || exit 0

TAB=$(printf '\t')

broken=$(find "$KB" -type f -name '*.md' ! -path "$KB/tasks/*" ! -path "$KB/README.md" \
	| sort | while IFS= read -r f; do
	sources "$f" | while IFS="$TAB" read -r line path target; do
		case "$target" in
		# Outside the project is not a pointer this check can vouch for.
		/*|..|../*|*/../*|*/..) found=no ;;
		*) if [ -e "$PROJECT/$target" ]; then found=yes; else found=no; fi ;;
		esac
		[ "$found" = yes ] || printf '%s:%s → %s\n' "knowledge-base/${f#"$KB"/}" "$line" "$path"
	done
done)

[ -z "$broken" ] && exit 0
printf '%s\n' "$broken"
exit 1
