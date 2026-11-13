#!/bin/sh
# `shipped` means summary.md exists. It says nothing about a pushed branch or an MR.
set -eu

usage() {
	echo "usage: task-list.sh <project-dir> [--next /baozi-<command> | --newest <state>[,<state>...] | --newest-not <state>[,<state>...]]" >&2
	echo "  --next prints the newest task whose next step is that command" >&2
	echo "  --newest prints the newest task in one of those states, --newest-not the newest in none of them" >&2
	echo "  each exits 1 with nothing printed when no task matches" >&2
	exit 2
}

FILTER=""
WANT=""
case $# in
1) ;;
3)
	[ -n "$3" ] || usage
	case "$2" in
	--next | --newest | --newest-not) FILTER=$2; WANT=$3 ;;
	*) usage ;;
	esac
	;;
*) usage ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"
if [ ! -d "$TASKS" ]; then
	[ -z "$FILTER" ] || exit 1
	exit 0
fi

select_rows() {
	if [ -z "$FILTER" ]; then
		cat
		return
	fi
	awk -F'\t' -v filter="$FILTER" -v want="$WANT" '
		BEGIN { n = split(want, list, ","); for (i = 1; i <= n; i++) states[list[i]] = 1 }
		{
			if (filter == "--next") hit = ($3 == want)
			else if (filter == "--newest") hit = ($2 in states)
			else hit = !($2 in states)
		}
		hit && !found { print $1; found = 1 }
		END { exit !found }
	'
}

# An empty breakdown is not done: /baozi-implement has not copied the plan's items
# in yet.
breakdown_done() {
	awk -v part=done -f "$CLAUDE_DIR/scripts/breakdown.awk" "$2" "$1"
}

# A Draft hotfix plan goes back to /baozi-hotfix and a fix plan to /baozi-task, because
# each writes the plan with its requirement in one sitting.
replan() {
	_rp_parse="$CLAUDE_DIR/scripts/doc-parse.awk"
	_rp_kind=$(awk -v part=field -v name=Kind -f "$_rp_parse" "$2")
	if [ "$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$1" plan)" != Draft ]
	then echo /baozi-plan
	else
		case "$_rp_kind" in
		hotfix) echo /baozi-hotfix ;;
		fix) echo /baozi-task ;;
		*) echo /baozi-plan ;;
		esac
	fi
}

gate_passes() {
	sh "$CLAUDE_DIR/scripts/plan-gate.sh" "$PROJECT" "$1" >/dev/null 2>&1
}

# [!NOTE] Fail is read too, from reports written before the template followed
# components.md.
failed() {
	[ -f "$1/test-report.md" ] || return 1
	case "$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$(basename -- "$1")" test)" in
	Fail* | '[!DANGER] Fail'* | '[!NOTE] Fail'*) return 0 ;;
	esac
	return 1
}

kind_of() {
	for _ko_file in "$1/plan.md" "$1/summary.md" "$1/requirement.md"; do
		[ -f "$_ko_file" ] || continue
		_ko_value=$(awk -v part=field -v name=Kind -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$_ko_file")
		case "$_ko_value" in
		'' | '{{'*) ;;
		*) printf '%s' "$_ko_value"; return ;;
		esac
	done
	printf '%s' -
}

find "$TASKS" -mindepth 1 -maxdepth 1 -type d | sort -r | while IFS= read -r dir; do
	name=$(basename -- "$dir")
	if   [ -f "$dir/lesson-learned.md" ]; then state=learned;     next="-"
	elif [ -f "$dir/summary.md" ];      then
		state=shipped
		# A trivial or small task needs no lesson. An investigation or a prototype
		# changes no code, so it has no lesson about code to write.
		case "$(awk -v part=field -v name=Kind -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$dir/summary.md")" in
		quick|investigation|prototype) next="-" ;;
		*)
			case "$(sh "$CLAUDE_DIR/scripts/task-size.sh" "$PROJECT" "$name" 2>/dev/null | cut -f1)" in
			trivial|small) next="-" ;;
			*) next="/baozi-learn" ;;
			esac
			;;
		esac
	elif [ -f "$dir/review.md" ];       then
		state=reviewed
		rc=0
		sh "$CLAUDE_DIR/scripts/review-gate.sh" "$PROJECT" "$name" >/dev/null 2>&1 || rc=$?
		case $rc in
		0)
			if failed "$dir"; then
				next="/baozi-implement-debug"
			else
				rc=0
				sh "$CLAUDE_DIR/scripts/test-gate.sh" "$PROJECT" "$name" >/dev/null 2>&1 || rc=$?
				case $rc in
				1|3) next="/baozi-test" ;;
				*) next="/baozi-ship" ;;
				esac
			fi
			;;
		3) next="/baozi-review" ;;
		*) next="/baozi-implement-review-fix" ;;
		esac
	elif [ -f "$dir/test-report.md" ];  then
		state=tested
		if failed "$dir"
		then next="/baozi-implement-debug"
		else next="/baozi-review"
		fi
	elif [ -f "$dir/progress.md" ];     then
		if ! gate_passes "$name"
		then state=drafted; next=$(replan "$name" "$dir/plan.md")
		else
			state=implementing
			if breakdown_done "$dir/progress.md" "$dir/plan.md"
			then next="/baozi-test"
			else next="/baozi-implement"
			fi
		fi
	elif [ -f "$dir/plan.md" ];         then
		if gate_passes "$name"
		then state=planned; next="/baozi-implement"
		else state=drafted; next=$(replan "$name" "$dir/plan.md")
		fi
	elif [ -f "$dir/requirement.md" ];  then state=specified;    next="/baozi-plan"
	else continue
	fi
	# The on-hold check below runs after the resume note and wins.
	case "$state" in
		shipped|learned) ;;
		*) if [ -f "$dir/resume.md" ]; then next="/baozi-pause resume"; fi ;;
	esac
	# Work already shipped cannot be paused.
	case "$state" in
		shipped|learned) ;;
		*) if grep -q '^On hold:' "$dir/requirement.md" 2>/dev/null
		   then state=on-hold; next="-"
		   fi ;;
	esac
	case "$state" in
	shipped|learned|on-hold) ;;
	*)
		deps=$(sed -n 's/^Blocked by:[[:space:]]*//p' "$dir/requirement.md" 2>/dev/null | head -n 1)
		waiting=$(printf '%s\n' "$deps" | tr ',' '\n' | while IFS= read -r dep; do
			dep=$(printf '%s' "$dep" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
			[ -n "$dep" ] || continue
			[ -f "$TASKS/$dep/summary.md" ] || printf '%s, ' "$dep"
		done | sed 's/, $//')
		if [ -n "$waiting" ]; then state=blocked; next="waits for $waiting"; fi
		;;
	esac
	printf '%s\t%s\t%s\t%s\n' "$name" "$state" "$next" "$(kind_of "$dir")"
done | select_rows
