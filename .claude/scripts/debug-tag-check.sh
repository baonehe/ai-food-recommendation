#!/bin/sh
set -eu

usage() { echo 'usage: debug-tag-check.sh <project-dir> [<task-name>]' >&2; }
[ "${1:-}" = --help ] && { usage; exit 0; }
[ "$#" -ge 1 ] && [ "$#" -le 2 ] || { usage; exit 2; }
PROJECT=$(CDPATH= cd -- "$1" && pwd) || { usage; exit 2; }
CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
base=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" "$@" 2>"$TMP/err") || { cat "$TMP/err" >&2; exit 3; }
tab=$(printf '\t')
base=${base%%"$tab"*}
cd "$PROJECT"
{
 git -c core.quotePath=false diff --name-only --no-renames --diff-filter=AM "$base" --
 git -c core.quotePath=false ls-files --others --exclude-standard
} | sed 's/^"\(.*\)"$/\1/' | sort -u > "$TMP/files"
: > "$TMP/hits"
while IFS= read -r file; do
 [ -f "$file" ] || continue
 if git ls-files --error-unmatch -- "$file" >/dev/null 2>&1; then
  git diff --no-color --no-ext-diff --no-renames -U0 "$base" -- "$file" |
  awk -v file="$file" '
   /^@@ / { split($0, h, " +"); split(h[3], n, ","); line=substr(n[1],2)+0; next }
   /^\+\+\+/ { next }
   /^\+/ { text=substr($0,2); if (text ~ /\[DEBUG-[0-9A-Fa-f]+\]/) printf "%s:%d: %s\n", file, line, text; line++; next }
  ' >> "$TMP/hits"
 else
  awk -v file="$file" '$0 ~ /\[DEBUG-[0-9A-Fa-f]+\]/ { printf "%s:%d: %s\n", file, NR, $0 }' "$file" >> "$TMP/hits"
 fi
done < "$TMP/files"
[ -s "$TMP/hits" ] || exit 0
cat "$TMP/hits"
exit 1
