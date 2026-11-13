#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: growth-index.sh <project-dir>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
PROJECT_NAME=$(basename -- "$PROJECT")
TASKS="$PROJECT/knowledge-base/tasks"

ERR=$(mktemp)
if ! DEV_HOME=$(sh "$CLAUDE_DIR/scripts/growth-home.sh" 2>"$ERR"); then
	echo "✗ the developer layer is unavailable. The ledger step is skipped." >&2
	cat "$ERR" >&2
	rm -f "$ERR"
	exit 1
fi
cat "$ERR" >&2
rm -f "$ERR"

LEDGER="$DEV_HOME/growth/ledger.tsv"
touch "$LEDGER"

[ -d "$TASKS" ] || exit 0

NEW=$(mktemp)
OUT=$(mktemp)
trap 'rm -f "$NEW" "$OUT"' EXIT

find "$TASKS" -mindepth 1 -maxdepth 1 -type d | sort | while IFS= read -r dir; do
	lesson="$dir/lesson-learned.md"
	[ -f "$lesson" ] || continue
	task=$(basename -- "$dir")
	date=$(printf '%s' "$task" | cut -c1-10)
	awk -v proj="$PROJECT_NAME" -v task="$task" -v date="$date" '
		/growth:end/ && inside { exit }
		/growth:begin/ && !inside { inside = 1; next }
		inside && /^\|/ {
			sub(/^\|[ \t]*/, "")
			sub(/[ \t]*\|[ \t]*$/, "")
			gsub(/[ \t]*\|[ \t]*/, " ")
		}
		inside && NF == 2 && $2 ~ /^[0-9]+$/ {
			printf "%s\t%s\t%s\t%s\t%s\n", proj, task, date, $1, $2
		}
	' "$lesson"
done > "$NEW"

[ -s "$NEW" ] || exit 0

awk -F'\t' -v OFS='\t' -v out="$OUT" '
	FNR == NR { old[$1 FS $2 FS $4] = $0; next }
	{
		key = $1 FS $2 FS $4
		newkeys[key] = 1
		result[key] = $0
		if (!(key in old) || old[key] != $0) print $0
	}
	END {
		for (k in old)    if (!(k in newkeys)) print old[k] > out
		for (k in result) print result[k] > out
	}
' "$LEDGER" "$NEW"

mv "$OUT" "$LEDGER"
