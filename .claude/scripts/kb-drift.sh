#!/bin/sh
set -eu

usage() { echo 'usage: kb-drift.sh <project-dir>' >&2; }
[ "${1:-}" = --help ] && { usage; exit 0; }
[ "$#" -eq 1 ] || { usage; exit 2; }
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd) || { usage; exit 2; }
KB="$PROJECT/knowledge-base"
[ -d "$KB" ] || exit 0
TAB=$(printf '\t')
find "$KB" -type f -name '*.md' | LC_ALL=C sort | while IFS= read -r page; do
 verified=$(sed -n 's/^Verified against code:.* at \([0-9a-fA-F]\{7,\}\).*$/\1/p' "$page" | head -n 1)
 [ -n "$verified" ] || continue
 git -C "$PROJECT" rev-parse -q --verify "$verified^{commit}" >/dev/null 2>&1 || continue
 sh "$SCRIPTS/kb-pointer-check.sh" --sources "$page" | while IFS="$TAB" read -r _ _ cited; do
  [ -n "$cited" ] || continue
  changed=$(git -C "$PROJECT" log -1 --format=%h "$verified..HEAD" -- "$cited" 2>/dev/null)
  [ -n "$changed" ] || continue
  printf '⚠ %s verified at %s, %s changed since in %s\n' "${page#"$KB"/}" "$verified" "$cited" "$changed"
 done
done
