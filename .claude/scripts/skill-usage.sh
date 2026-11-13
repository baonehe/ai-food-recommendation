#!/bin/sh
set -u

usage() {
	echo "usage: skill-usage.sh [project-dir]" >&2
	echo "Prints count, last date used, and name for every skill in this .claude/skills/ and every skill the log holds, the most used first." >&2
	echo "With a project directory, counts only the calls made in that project." >&2
	exit 2
}

[ $# -le 1 ] || usage
case "${1:-}" in -*) usage ;; esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CLAUDE_DIR=$(dirname -- "$SCRIPTS")
PROJECT=''
if [ $# -eq 1 ]; then
	PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || { echo "✗ cannot enter $1" >&2; exit 2; }
fi
HOME_DIR=$(sh "$SCRIPTS/growth-home.sh" --path) || exit 1
LOG="$HOME_DIR/skill-usage.tsv"
TAB=$(printf '\t')

{
	for f in "$CLAUDE_DIR"/skills/*/SKILL.md; do
		[ -f "$f" ] || continue
		printf 'shipped\t%s\n' "$(basename -- "$(dirname -- "$f")")"
	done
	[ ! -f "$LOG" ] ||
		awk -F '\t' -v project="$PROJECT" 'NF == 3 && (project == "" || $2 == project) { printf "used\t%s\t%s\n", $3, $1 }' "$LOG"
} | awk -F '\t' '
	$1 == "shipped" { if (!($2 in count)) count[$2] = 0; next }
	{ count[$2]++; if ($3 > last[$2]) last[$2] = $3 }
	END { for (s in count) printf "%d\t%s\t%s\n", count[s], ((s in last) ? last[s] : "-"), s }
' | LC_ALL=C sort -t "$TAB" -k1,1nr -k3,3
