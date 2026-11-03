#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: kb-pointer-check.sh <project-dir>" >&2; exit 2; }
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
[ -d "$KB" ] || exit 0

TAB=$(printf '\t')

broken=$(find "$KB" -type f -name '*.md' ! -path "$KB/tasks/*" ! -path "$KB/README.md" \
	| sort | while IFS= read -r f; do
	awk '
		/^[[:space:]]*Source:/ {
			s = $0
			while (match(s, /`[^`]+`/)) {
				print FNR "\t" substr(s, RSTART + 1, RLENGTH - 2)
				s = substr(s, RSTART + RLENGTH)
			}
		}
	' "$f" | while IFS="$TAB" read -r line path; do
		# A `#anchor` names a place inside the file; the file is what must exist.
		target=${path%%#*}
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
