#!/bin/sh
set -eu

usage() {
	echo "usage: flow-next.sh <project-dir> <task-name>" >&2
	echo "       flow-next.sh --record <project-dir> <task-name> <role>" >&2
	echo "       flow-next.sh --init <project-dir> <task-name> <preset>" >&2
	echo "       flow-next.sh --approve <project-dir> <task-name>" >&2
	echo "       flow-next.sh --log <project-dir> <task-name> <event> <text>" >&2
	echo "       flow-next.sh --add <project-dir> <task-name> <role> <reason>" >&2
	echo "       flow-next.sh --drop <project-dir> <task-name> <role> <reason>" >&2
	echo "Prints <action><TAB><reason>. The action is a role, stop, or done." >&2
	exit 2
}

MODE=next
case "${1:-}" in
--record) MODE=record; [ $# -eq 4 ] || usage; shift ;;
--init) MODE=init; [ $# -eq 4 ] || usage; shift ;;
--approve) MODE=approve; [ $# -eq 3 ] || usage; shift ;;
--log) MODE=log; [ $# -eq 5 ] || usage; shift ;;
--add) MODE=add; [ $# -eq 5 ] || usage; shift ;;
--drop) MODE=drop; [ $# -eq 5 ] || usage; shift ;;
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
ROLES=" baozi-librarian baozi-planner baozi-coder baozi-tester baozi-debugger baozi-reviewer baozi-shipper "
MAX_ROUNDS=3
HEADING="## Repair rounds"
LOG_HEADING="## Log"
NL='
'

write_flow() {
	tmp=$(mktemp "$FLOW.XXXXXX")
	FLOW_ADD=$4 awk -v tick="$1" -v untick=" $2 " -v heading="$3" '
		BEGIN { add = ENVIRON["FLOW_ADD"] }
		/^- \[[ x]\] [^ ]+$/ {
			k++
			role = substr($0, 7)
			if (k == tick) $0 = "- [x] " role
			else if (substr($0, 4, 1) == "x" && index(untick, " " role " ")) $0 = "- [ ] " role
		}
		{ line[++n] = $0 }
		END {
			if (add == "") { for (i = 1; i <= n; i++) print line[i]; exit }
			h = 0
			for (i = 1; i <= n; i++) if (line[i] == heading) { h = i; break }
			if (!h) {
				end = n
				while (end > 0 && line[end] == "") end--
				for (i = 1; i <= end; i++) print line[i]
				if (end) print ""
				print heading
				print ""
				print add
				exit
			}
			nx = n + 1
			for (i = h + 1; i <= n; i++) if (line[i] ~ /^## /) { nx = i; break }
			last = nx - 1
			while (last > h && line[last] == "") last--
			for (i = 1; i <= last; i++) print line[i]
			if (last == h) print ""
			print add
			if (nx <= n) { print ""; for (i = nx; i <= n; i++) print line[i] }
		}
	' "$FLOW" > "$tmp"
	mv "$tmp" "$FLOW"
}

log_line() {
	write_flow 0 "" "$LOG_HEADING" "- $(date -u +%Y-%m-%dT%H:%M:%SZ) $1: $2"
}

if [ "$MODE" = init ]; then
	check_name "$3"
	PRESET="$CLAUDE_DIR/templates/flows/$3.md"
	[ -f "$PRESET" ] || { echo "✗ no preset named $3 in .claude/templates/flows/" >&2; exit 1; }
	[ -d "$DIR" ] || { echo "✗ no task folder knowledge-base/tasks/$TASK" >&2; exit 1; }
	[ ! -e "$FLOW" ] || { echo "✗ knowledge-base/tasks/$TASK/flow.md already exists" >&2; exit 1; }
	steps=$(grep -E '^- \[ \] [^ ]+$' "$PRESET" || true)
	[ -n "$steps" ] || { echo "✗ preset $3 lists no step" >&2; exit 1; }
	dispatch=$(sh "$CLAUDE_DIR/scripts/flow-config.sh" "$PROJECT" dispatch) || exit 1
	tmp=$(mktemp "$FLOW.XXXXXX")
	printf '# Flow for %s\n\nPreset: %s\nDispatch: %s\n\n%s\n\n%s\n' "$TASK" "$3" "$dispatch" "$steps" "$HEADING" > "$tmp"
	mv "$tmp" "$FLOW"
	agreed=$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$TASK" requirement 2>/dev/null) || agreed=''
	by=''
	[ ! -f "$DIR/plan.md" ] || by=$(awk -v part=field -v name='Approved by' -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$DIR/plan.md")
	if [ "$agreed" = Agreed ] && [ "$by" != continuous ]; then
		log_line stop "requirement approved by the user before the flow started"
	fi
	exit 0
fi

[ -f "$FLOW" ] || { echo "✗ no flow.md in knowledge-base/tasks/$TASK" >&2; exit 1; }

if [ "$MODE" = log ]; then
	case "$3" in
	'' | *[!a-z-]* | -*) echo "✗ the event must be one lowercase word: $3" >&2; exit 2 ;;
	esac
	case "$4" in
	'' | *"$NL"*) echo "✗ the text must be one non-empty line" >&2; exit 2 ;;
	esac
	log_line "$3" "$4"
	exit 0
fi

if [ "$MODE" = add ] || [ "$MODE" = drop ]; then
	case "$ROLES" in
	*" $3 "*) ;;
	*) echo "✗ unknown role: $3" >&2; exit 2 ;;
	esac
	case "$4" in
	'' | *"$NL"*) echo "✗ the reason must be one non-empty line" >&2; exit 2 ;;
	esac
	tmp=$(mktemp "$FLOW.XXXXXX")
	if [ "$MODE" = add ]; then
		where=$(awk '
			/^- \[ \] [^ ]+$/ { print "before " substr($0, 7); found = 1; exit }
			END { if (!found) print "after the last step" }
		' "$FLOW")
		ROLE=$3 awk '
			BEGIN { role = ENVIRON["ROLE"] }
			/^- \[[ x]\] [^ ]+$/ { last = NR }
			{ line[NR] = $0 }
			/^- \[ \] [^ ]+$/ && !at { at = NR }
			END {
				if (!at) at = last + 1
				for (i = 1; i <= NR; i++) {
					if (i == at) print "- [ ] " role
					print line[i]
				}
				if (at > NR) print "- [ ] " role
			}
		' "$FLOW" > "$tmp"
		if ! grep -qE '^- \[[ x]\] [^ ]+$' "$FLOW"; then
			rm -f "$tmp"
			echo "✗ flow.md lists no step" >&2
			exit 1
		fi
		mv "$tmp" "$FLOW"
		log_line decide "added $3 $where: $4"
		exit 0
	fi
	case "$3" in
	baozi-tester | baozi-reviewer | baozi-shipper)
		rm -f "$tmp"
		echo "✗ $3 writes the report a ship gate reads, so it stays in the flow" >&2
		exit 1
		;;
	esac
	if ! grep -qxF -- "- [ ] $3" "$FLOW"; then
		rm -f "$tmp"
		echo "✗ flow.md has no open $3 step" >&2
		exit 1
	fi
	ROLE=$3 awk '
		!done && $0 == "- [ ] " ENVIRON["ROLE"] { done = 1; next }
		{ print }
	' "$FLOW" > "$tmp"
	mv "$tmp" "$FLOW"
	log_line decide "dropped $3: $4"
	exit 0
fi

role_skipped() {
	case "$1" in
	baozi-planner) step=plan ;;
	baozi-coder) step=implement ;;
	baozi-debugger) step=debug ;;
	baozi-tester) step=test ;;
	baozi-reviewer) step=review ;;
	baozi-shipper) step=ship ;;
	*) return 1 ;;
	esac
	sh "$CLAUDE_DIR/scripts/task-step.sh" "$PROJECT" "$TASK" "$step" >/dev/null 2>&1
}

steps=$(awk '/^- \[[ x]\] [^ ]+$/ { print (substr($0, 4, 1) == "x" ? "x" : "o") " " substr($0, 7) }' "$FLOW")
[ -n "$steps" ] || { echo "✗ flow.md lists no step" >&2; exit 1; }

open_idx=0
open_role=""
last=""
passed_over=0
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
		elif role_skipped "$role"; then
			passed_over=1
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
SECURITY_STOP=""

ACTION=""
REASON=""
LOOP=""
LOOP_ON=$(sh "$CLAUDE_DIR/scripts/flow-config.sh" "$PROJECT" loop-on)
REPAIR_ROLE=$(sh "$CLAUDE_DIR/scripts/flow-config.sh" "$PROJECT" repair-role)

open_findings() {
	awk -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$DIR/review.md" \
		| awk -F'\t' -v sec="$1" -v domain="$2" '$1 == "OK" && $2 == sec && (domain == "" || $3 == domain) && $4 == 0 && $5 == 0' \
		| wc -l | tr -d ' '
}

review_repair() {
	if [ "$review_rounds" -ge "$MAX_ROUNDS" ]; then
		ACTION=stop; REASON="$1 still open after $MAX_ROUNDS review rounds"
	else
		ACTION=$REPAIR_ROLE; REASON="review.md has $1"; LOOP=review
	fi
}

decide() {
	if [ "$last" = baozi-tester ] && ! role_skipped baozi-tester; then
		report="$DIR/test-report.md"
		if [ ! -f "$report" ]; then
			ACTION=stop; REASON="baozi-tester is ticked but the task has no test-report.md"; return
		fi
		status=$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$TASK" test)
		case "$status" in
		Fail* | '[!DANGER] Fail'* | '[!NOTE] Fail'*)
			if [ "$test_rounds" -ge "$MAX_ROUNDS" ]; then
				ACTION=stop; REASON="tests still fail after $MAX_ROUNDS debugger rounds"
			else
				ACTION=baozi-debugger; REASON="test-report.md says Fail"; LOOP=test
			fi
			return
			;;
		Pass* | 'Not applicable'* | '[!SUCCESS] Pass'* | '[!QUOTE] Not applicable'*) ;;
		*)
			ACTION=stop; REASON="test-report.md is not Pass, Fail, or Not applicable"; return
			;;
		esac
	fi
	if [ "$last" = baozi-reviewer ] && ! role_skipped baozi-reviewer; then
		if [ ! -f "$DIR/review.md" ]; then
			ACTION=stop; REASON="baozi-reviewer is ticked but the task has no review.md"; return
		fi
		rc=0
		sh "$CLAUDE_DIR/scripts/review-gate.sh" "$PROJECT" "$TASK" >/dev/null 2>&1 || rc=$?
		case $rc in
		0)
			if [ "$LOOP_ON" = yellow ]; then
				yellow=$(open_findings 🟡 "")
				if [ "$yellow" -gt 0 ]; then
					review_repair "$yellow open 🟡 finding(s), and loop-on is yellow"
					return
				fi
			fi
			;;
		1)
			security=$(open_findings 🔴 security-review)
			if [ "$security" -gt 0 ] && ! grep -q -x -- "- security $((review_rounds + 1)): approved by the user" "$FLOW"; then
				ACTION=stop; SECURITY_STOP=1
				REASON="review.md has $security open 🔴 security finding(s), so the user decides before a fix runs, then flow-next.sh --approve"
			else
				review_repair "open 🔴 findings"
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
		[ "$passed_over" = 0 ] || REASON="every step in flow.md is ticked or skipped"
	fi
}
decide

if [ "$MODE" = next ]; then
	printf '%s\t%s\n' "$ACTION" "$REASON"
	exit 0
fi


if [ "$MODE" = approve ]; then
	[ -n "$SECURITY_STOP" ] || { echo "✗ flow is not at a security stop; flow-next.sh says $ACTION ($REASON)" >&2; exit 1; }
	write_flow 0 "" "$HEADING" "- security $((review_rounds + 1)): approved by the user"
	log_line approve "security finding(s) in review round $((review_rounds + 1)), approved by the user"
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
note="$ROLE ticked"
case "$LOOP" in
'') tick=$open_idx ;;
test) untick="baozi-tester"; round="- test $((test_rounds + 1)): $ROLE"; note="$ROLE, test round $((test_rounds + 1))" ;;
review)
	untick="baozi-tester baozi-reviewer"
	[ "$ROLE" != baozi-planner ] || untick="baozi-coder $untick"
	round="- review $((review_rounds + 1)): $ROLE"; note="$ROLE, review round $((review_rounds + 1))" ;;
esac

write_flow "$tick" "$untick" "$HEADING" "$round"
log_line record "$note"
