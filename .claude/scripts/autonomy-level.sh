#!/bin/sh
# The shipped template is never read: trusted is something a project chooses.
set -eu

[ $# -eq 1 ] || { echo "usage: autonomy-level.sh <project-dir>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
CONFIG="$PROJECT/.claude/autonomy.yml"
TESTING="$PROJECT/knowledge-base/TESTING.md"

guided() { printf 'guided\t%s\n' "$1"; exit 0; }

[ -f "$CONFIG" ] || guided ".claude/autonomy.yml is absent"

value=$(awk '
	/^level:/ {
		v = $0
		sub(/^level:[ \t]*/, "", v)
		sub(/[ \t]+#.*$/, "", v)
		sub(/[ \t]+$/, "", v)
		print v
		exit
	}
' "$CONFIG")

case "$value" in
guided) guided "level is guided" ;;
trusted|continuous) ;;
*) guided "level is ${value:-blank} in .claude/autonomy.yml, not guided, trusted, or continuous" ;;
esac

state=$(sh "$CLAUDE_DIR/scripts/kb-status.sh" "$PROJECT" | awk -F'\t' '$3 == "TESTING.md" { print $2 }')
[ "$state" = filled ] || guided "TESTING.md is ${state:-missing}, so the Handover checklist is not evidence"

rows=$(awk -v part=section -v name="Handover checklist" -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$TESTING" \
	| awk -F'|' '
		/^[ \t]*\|[ \t:-]+\|/ && !/[A-Za-z0-9]/ { seen = 1; next }
		seen && /^[ \t]*\|/ {
			step = $2; pass = $4
			gsub(/^[ \t]+|[ \t]+$/, "", step)
			gsub(/^[ \t]+|[ \t]+$/, "", pass)
			print (pass == "" ? "empty" : "ok") "\t" step
		}
	')

[ -n "$rows" ] || guided "TESTING.md has no Handover checklist row"

empty=$(printf '%s\n' "$rows" | awk -F'\t' '$1 == "empty" { print $2; exit }')
[ -z "$empty" ] || guided "Handover row \"$empty\" in TESTING.md has no pass condition"

printf '%s\tlevel is %s and every Handover row has a pass condition\n' "$value" "$value"
