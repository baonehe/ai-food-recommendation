#!/bin/sh
set -eu

usage() {
	echo "usage: flow-next.sh <project-dir> <task-name>" >&2
	echo "       flow-next.sh --record <project-dir> <task-name> <role>" >&2
	echo "       flow-next.sh --init <project-dir> <task-name> <preset>" >&2
	echo "Prints <action><TAB><reason>. The action is a role, stop, or done." >&2
	exit 2
}

MODE=next
case "${1:-}" in
--record) MODE=record; [ $# -eq 4 ] || usage; shift ;;
--init) MODE=init; [ $# -eq 4 ] || usage; shift ;;
*) [ $# -eq 2 ] || usage ;;
esac

check_name() {
	case "$1" in
	'' | */* | *..* | .*) echo "✗ not a valid name: $1" >&2; exit 2 ;;
	esac
}
check_name "$2"

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ -d "$1" ] || { echo "✗ no such directory: $1" >&2; exit 1; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK=$2
DIR="$PROJECT/knowledge-base/tasks/$TASK"
FLOW="$DIR/flow.md"
ROLES=" bao-knowledge bao-planner bao-coder bao-tester bao-debugger bao-reviewer bao-shipper "
MAX_ROUNDS=3
HEADING="## Repair rounds"

if [ "$MODE" = init ]; then
	check_name "$3"
	PRESET="$CLAUDE_DIR/templates/flows/$3.md"
	[ -f "$PRESET" ] || { echo "✗ no preset named $3 in .claude/templates/flows/" >&2; exit 1; }
	[ -d "$DIR" ] || { echo "✗ no task folder knowledge-base/tasks/$TASK" >&2; exit 1; }
	[ ! -e "$FLOW" ] || { echo "✗ knowledge-base/tasks/$TASK/flow.md already exists" >&2; exit 1; }
	steps=$(grep -E '^- \[ \] [^ ]+$' "$PRESET" || true)
	[ -n "$steps" ] || { echo "✗ preset $3 lists no step" >&2; exit 1; }
	tmp=$(mktemp "$FLOW.XXXXXX")
	printf '# Flow for %s\n\nPreset: %s\n\n%s\n\n%s\n' "$TASK" "$3" "$steps" "$HEADING" > "$tmp"
	mv "$tmp" "$FLOW"
	exit 0
fi

[ -f "$FLOW" ] || { echo "✗ no flow.md in knowledge-base/tasks/$TASK" >&2; exit 1; }

steps=$(awk '/^- \[[ x]\] [^ ]+$/ { print (substr($0, 4, 1) == "x" ? "x" : "o") " " substr($0, 7) }' "$FLOW")
[ -n "$steps" ] || { echo "✗ flow.md lists no step" >&2; exit 1; }

open_idx=0
open_role=""
last=""
n=0
while read -r mark role; do
	case "$ROLES" in
	*" $role "*) ;;
	*) echo "✗ unknown role in flow.md: $role" >&2; exit 1 ;;
	esac
	n=$((n + 1))
	if [ -z "$open_role" ]; then
		if [ "$mark" = x ]; then
			last=$role
		else
			open_idx=$n
			open_role=$role
		fi
	fi
done <<EOF
$steps
EOF

test_rounds=$(grep -c -E '^- test [0-9]+: ' "$FLOW" || true)
review_rounds=$(grep -c -E '^- review [0-9]+: ' "$FLOW" || true)

ACTION=""
REASON=""
LOOP=""

decide() {
	if [ "$last" = bao-tester ]; then
		report="$DIR/test-report.md"
		if [ ! -f "$report" ]; then
			ACTION=stop; REASON="bao-tester is ticked but the task has no test-report.md"; return
		fi
		if grep -Eq '^> \[!(DANGER|NOTE)\] Fail' "$report"; then
			if [ "$test_rounds" -ge "$MAX_ROUNDS" ]; then
				ACTION=stop; REASON="tests still fail after $MAX_ROUNDS debugger rounds"
			else
				ACTION=bao-debugger; REASON="test-report.md says Fail"; LOOP=test
			fi
			return
		fi
		if ! grep -Eq '^> \[!SUCCESS\] Pass|^> \[!QUOTE\] Not applicable' "$report"; then
			ACTION=stop; REASON="test-report.md is not Pass, Fail, or Not applicable"; return
		fi
	fi
	if [ "$last" = bao-reviewer ]; then
		if [ ! -f "$DIR/review.md" ]; then
			ACTION=stop; REASON="bao-reviewer is ticked but the task has no review.md"; return
		fi
		rc=0
		sh "$CLAUDE_DIR/scripts/review-gate.sh" "$PROJECT" "$TASK" >/dev/null 2>&1 || rc=$?
		case $rc in
		0) ;;
		1)
			if [ "$review_rounds" -ge "$MAX_ROUNDS" ]; then
				ACTION=stop; REASON="🔴 findings still open after $MAX_ROUNDS coder rounds"
			else
				ACTION=bao-coder; REASON="review.md has open 🔴 findings"; LOOP=review
			fi
			return
			;;
		*)
			ACTION=stop; REASON="review-gate.sh exits $rc on review.md, so the reviewer must run again"; return
			;;
		esac
	fi
	if [ -n "$open_role" ]; then
		ACTION=$open_role; REASON="next step in flow.md"
	else
		ACTION=done; REASON="every step in flow.md is ticked"
	fi
}
decide

if [ "$MODE" = next ]; then
	printf '%s\t%s\n' "$ACTION" "$REASON"
	exit 0
fi

ROLE=$3
case "$ACTION" in
stop | done) echo "✗ flow is at $ACTION ($REASON), so nothing is recorded" >&2; exit 1 ;;
esac
[ "$ROLE" = "$ACTION" ] || { echo "✗ $ROLE is not next; flow-next.sh says $ACTION ($REASON)" >&2; exit 1; }

tick=0
untick=""
round=""
case "$LOOP" in
'') tick=$open_idx ;;
test) untick="bao-tester"; round="- test $((test_rounds + 1)): $ROLE" ;;
review) untick="bao-tester bao-reviewer"; round="- review $((review_rounds + 1)): $ROLE" ;;
esac

tmp=$(mktemp "$FLOW.XXXXXX")
awk -v tick="$tick" -v untick=" $untick " -v round="$round" -v heading="$HEADING" '
	/^- \[[ x]\] [^ ]+$/ {
		n++
		role = substr($0, 7)
		if (n == tick) $0 = "- [x] " role
		else if (substr($0, 4, 1) == "x" && index(untick, " " role " ")) $0 = "- [ ] " role
	}
	$0 == heading { seen = 1 }
	{ print; blank = ($0 == ""); if (!blank) last = $0 }
	END {
		if (round == "") exit
		if (!seen) { if (!blank) print ""; print heading; last = heading; blank = 0 }
		if (last == heading && !blank) print ""
		print round
	}
' "$FLOW" > "$tmp"
mv "$tmp" "$FLOW"
