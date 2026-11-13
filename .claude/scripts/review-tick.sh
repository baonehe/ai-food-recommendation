#!/bin/sh
set -eu

usage() {
	echo 'usage: review-tick.sh <project-dir> <task-name> <file:line> [--text <fragment>] fixed|fp <reason>|accepted <reason>|move <new-line>'
	echo 'accepted ticks a 🟡 or 🟢 finding the user chose to keep, and refuses a 🔴 one.'
	echo 'Exit codes: 0 ticked · 1 refused · 2 usage'
}

[ $# -ge 4 ] || { usage >&2; exit 2; }
PROJECT=$1
TASK=$2
LOCATION=$3
shift 3
case "$TASK" in
*/*|*..*) echo "✗ task name must not contain '/' or '..': $TASK" >&2; exit 2 ;;
esac
TEXT=''
if [ "$1" = --text ]; then
	[ $# -ge 3 ] || { usage >&2; exit 2; }
	TEXT=$2
	shift 2
fi
ACTION=$1
shift
REASON=''
case "$ACTION" in
fixed) [ $# -eq 0 ] || { usage >&2; exit 2; } ;;
fp | accepted)
	[ $# -eq 1 ] || { usage >&2; exit 2; }
	REASON=$1
	printf '%s\n' "$REASON" | grep -q '[^[:space:]]' || { usage >&2; exit 2; }
	;;
move)
	[ $# -eq 1 ] || { usage >&2; exit 2; }
	printf '%s\n' "$1" | grep -Eqx '[1-9][0-9]*(-[1-9][0-9]*)?' || { usage >&2; exit 2; }
	MOVED="${LOCATION%:*}:$1"
	;;
*) usage >&2; exit 2 ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$PROJECT" && pwd)
REVIEW="$PROJECT/knowledge-base/tasks/$TASK/review.md"
[ -f "$REVIEW" ] || { echo '✗ This task has no review.md.' >&2; exit 1; }
TMP=$(mktemp -d "$(dirname -- "$REVIEW")/.review-tick.XXXXXX")
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

awk -v source=1 -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW" > "$TMP/parsed"
REVIEW_LOCATION="$LOCATION" REVIEW_TEXT="$TEXT" awk -F'\t' '
	$1 == "SOURCE" && $4 == 0 {
		line = $0
		sub(/^SOURCE\t[^\t]*\t[^\t]*\t[^\t]*\t[^\t]*\t/, "", line)
		loc = line
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+\[ \][ \t]+\([a-z0-9_-]+\)[ \t]+/, "", loc)
		if (!match(loc, /^[^ \t]+:[0-9]+(-[0-9]+)?:/)) next
		loc = substr(loc, 1, RLENGTH - 1)
		if (loc != ENVIRON["REVIEW_LOCATION"]) next
		print line > candidates
		if (index(line, ENVIRON["REVIEW_TEXT"])) print $2 "\t" $3
	}' candidates="$TMP/candidates" "$TMP/parsed" > "$TMP/matches"

matches=$(wc -l < "$TMP/matches" | tr -d ' ')
if [ "$matches" -ne 1 ]; then
	echo "✗ Expected one open finding at $LOCATION; found $matches. Use --text to select it." >&2
	[ ! -f "$TMP/candidates" ] || cat "$TMP/candidates" >&2
	exit 1
fi
line=$(cut -f1 "$TMP/matches")
if [ "$ACTION" = accepted ] && [ "$(cut -f2 "$TMP/matches")" = 🔴 ]; then
	echo "✗ A 🔴 finding cannot be accepted. Fix it, or mark it a false positive with the evidence." >&2
	exit 1
fi
round=$(awk -v part=field -v name=Round -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$REVIEW")
case "$round" in
'' | *[!0-9]*) round=1 ;;
esac
cp -p "$REVIEW" "$TMP/backup"
cp -p "$REVIEW" "$TMP/review"
if [ "$ACTION" = move ]; then
	REVIEW_FROM="$LOCATION:" REVIEW_TO="$MOVED:" awk -v target="$line" '
		NR == target {
			i = index($0, ENVIRON["REVIEW_FROM"])
			$0 = substr($0, 1, i - 1) ENVIRON["REVIEW_TO"] substr($0, i + length(ENVIRON["REVIEW_FROM"]))
		}
		{ print }
	' "$REVIEW" > "$TMP/review"
else
	case "$ACTION" in
	fixed) MARKER=" · fixed in round $round" ;;
	fp) MARKER=" · false positive: $REASON" ;;
	accepted) MARKER=" · accepted: $REASON" ;;
	esac
	REVIEW_MARKER="$MARKER" awk -v target="$line" '
		NR == target { sub(/\[ \]/, "[x]"); $0 = $0 ENVIRON["REVIEW_MARKER"] }
		{ print }
	' "$REVIEW" > "$TMP/review"
fi
mv "$TMP/review" "$REVIEW"
rc=0
sh "$CLAUDE_DIR/scripts/review-gate.sh" "$PROJECT" "$TASK" > "$TMP/gate" 2>&1 || rc=$?
if [ "$rc" -eq 3 ]; then
	mv "$TMP/backup" "$REVIEW"
	cat "$TMP/gate"
	exit 1
fi
cat "$TMP/gate"
exit 0
