#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
  watch-next.sh <project-dir>    reads Plane rows on stdin, one per work item:
                                 <identifier>\t<state name>\t<external_source>\t<external_id>
  prints one tab-separated line per item that needs an action:
    start <identifier> <task>
    refuse <identifier> <task|-> <reason>
    review <identifier> <task> <mr-url>
    blocked <identifier> <task> <reason>
    pause <identifier> <task>
    resume <identifier> <task>
EOF
	exit 2
}

[ $# -eq 1 ] || usage

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STORE="$SCRIPTS/batch-store.sh"
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"

cfg() { sh "$SCRIPTS/plane-config.sh" "$PROJECT" "$1"; }
RUNNING=$(cfg state_in_progress)
TODO=$(cfg state_todo)
BACKLOG=$(cfg state_backlog)
SOURCE=$(cfg source)
STATUS=$(sh "$SCRIPTS/watch-status.sh" "$PROJECT")

valid_name() {
	case "$1" in
	'' | */* | *..* | .*) return 1 ;;
	esac
	[ -d "$TASKS/$1" ]
}

task_by_source() {
	for _req in "$TASKS"/*/requirement.md; do
		[ -f "$_req" ] || continue
		if grep -qxF "Source: $1" "$_req"; then
			basename -- "$(dirname -- "$_req")"
			return 0
		fi
	done
	return 1
}

stalled() {
	printf '%s\n' "$STATUS" | awk -F'\t' -v t="$1" '$1 == t && $6 == "stalled" { f = 1 } END { exit !f }'
}

gate_reason() {
	printf '%s\n' "$1" | awk '
		NR == 1 { next }
		/^Why this is blocked/ { exit }
		/^[[:space:]]*$/ { next }
		/^  →/ { next }
		/, but:$/ { next }
		{ sub(/^[[:space:]]*✗[[:space:]]*/, ""); out = out (out == "" ? "" : "; ") $0 }
		END { print out }
	'
}

while IFS='	' read -r item state source ext || [ -n "$item" ]; do
	[ -n "$item" ] || continue

	task=""
	if [ -n "$ext" ]; then
		[ "$source" = "$SOURCE" ] && valid_name "$ext" && task=$ext
	else
		task=$(task_by_source "$item") || task=""
	fi

	bdir=""
	stage=""
	parked=""
	if [ -n "$task" ] && bdir=$(sh "$STORE" dir "$PROJECT" "$task" 2>/dev/null); then
		stage=$(sh "$STORE" get "$bdir" "$task" stage)
		parked=$(sh "$STORE" get "$bdir" "$task" parked)
		handed=$(sh "$STORE" get "$bdir" "$task" handed_over)
	else
		bdir=""
	fi

	if [ "$state" != "$RUNNING" ]; then
		[ -n "$bdir" ] && [ -z "$parked" ] && [ -z "$handed" ] || continue
		[ "$state" = "$TODO" ] || [ "$state" = "$BACKLOG" ] || continue
		case "$stage" in
		ready | merged | blocked | cancelled) ;;
		*) printf 'pause\t%s\t%s\n' "$item" "$task" ;;
		esac
		continue
	fi

	if [ -z "$task" ]; then
		printf 'refuse\t%s\t-\tno baoOS task\n' "$item"
		continue
	fi

	if [ -n "$bdir" ]; then
		case "$stage" in
		merged) ;;
		ready) printf 'review\t%s\t%s\t%s\n' "$item" "$task" "$(sh "$STORE" get "$bdir" "$task" mr_url)" ;;
		cancelled)
			if [ -n "$parked" ]; then
				printf 'refuse\t%s\t%s\tcancelled; start a new task\n' "$item" "$task"
			else
				printf 'blocked\t%s\t%s\tcancelled\n' "$item" "$task"
			fi
			;;
		*)
			if [ -n "$parked" ]; then
				printf 'resume\t%s\t%s\n' "$item" "$task"
			elif [ "$stage" = blocked ]; then
				reason=$(sh "$STORE" get "$bdir" "$task" reason)
				printf 'blocked\t%s\t%s\t%s\n' "$item" "$task" "${reason:-blocked}"
			elif stalled "$task"; then
				printf 'blocked\t%s\t%s\tstalled\n' "$item" "$task"
			fi
			;;
		esac
		continue
	fi

	if out=$(sh "$SCRIPTS/plan-gate.sh" "$PROJECT" "$task" 2>&1); then
		printf 'start\t%s\t%s\n' "$item" "$task"
	else
		printf 'refuse\t%s\t%s\t%s\n' "$item" "$task" "$(gate_reason "$out")"
	fi
done
