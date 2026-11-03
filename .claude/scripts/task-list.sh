#!/bin/sh
# `shipped` means summary.md exists. It says nothing about a pushed branch or an MR.
set -eu

[ $# -eq 1 ] || { echo "usage: task-list.sh <project-dir>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"
[ -d "$TASKS" ] || exit 0

# An empty breakdown is not done: /b-implement has not copied the plan's items
# in yet.
breakdown_done() {
	awk '
		/^#+[[:space:]]/ { inside = ($0 ~ /^##[[:space:]]+Breakdown[[:space:]]*$/); next }
		!inside { next }
		/^([-*+]|[0-9]+[.)])[ \t]+\[[xX]\]/ { ticked++; next }
		/^([-*+]|[0-9]+[.)])[ \t]+\[/      { open++ }
		END { exit !(ticked > 0 && open == 0) }
	' "$1"
}

# A Draft hotfix plan goes back to /b-hotfix and a fix plan to /b-task, because
# each writes the plan with its requirement in one sitting.
replan() {
	_rp_parse="$CLAUDE_DIR/scripts/doc-parse.awk"
	_rp_kind=$(awk -v part=field -v name=Kind -f "$_rp_parse" "$1")
	if [ "$(awk -v part=status -f "$_rp_parse" "$1")" != "[!NOTE] Draft" ]
	then echo /b-plan
	else
		case "$_rp_kind" in
		hotfix) echo /b-hotfix ;;
		fix) echo /b-task ;;
		*) echo /b-plan ;;
		esac
	fi
}

# Exit 4 is a plan that only needs checking against the code, so the task keeps
# the state its files say.
gate_passes() {
	_gp=0
	sh "$CLAUDE_DIR/scripts/plan-gate.sh" "$PROJECT" "$1" >/dev/null 2>&1 || _gp=$?
	[ "$_gp" -eq 0 ] || [ "$_gp" -eq 4 ]
}

# [!NOTE] Fail is read too, from reports written before the template followed
# components.md.
failed() {
	grep -Eq '^> \[!(DANGER|NOTE)\] Fail' "$1/test-report.md" 2>/dev/null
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
			*) next="/b-learn" ;;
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
				next="/b-implement-debug"
			else
				rc=0
				sh "$CLAUDE_DIR/scripts/test-gate.sh" "$PROJECT" "$name" >/dev/null 2>&1 || rc=$?
				case $rc in
				1) next="/b-test" ;;
				*) next="/b-ship" ;;
				esac
			fi
			;;
		3) next="/b-review" ;;
		*) next="/b-implement-review-fix" ;;
		esac
	elif [ -f "$dir/test-report.md" ];  then
		state=tested
		if failed "$dir"
		then next="/b-implement-debug"
		else next="/b-review"
		fi
	elif [ -f "$dir/progress.md" ];     then
		if ! gate_passes "$name"
		then state=drafted; next=$(replan "$dir/plan.md")
		else
			state=implementing
			if breakdown_done "$dir/progress.md"
			then next="/b-test"
			else next="/b-implement"
			fi
		fi
	elif [ -f "$dir/plan.md" ];         then
		if gate_passes "$name"
		then state=planned; next="/b-implement"
		else state=drafted; next=$(replan "$dir/plan.md")
		fi
	elif [ -f "$dir/requirement.md" ];  then state=specified;    next="/b-plan"
	else continue
	fi
	# The on-hold check below runs after the resume note and wins.
	case "$state" in
		shipped|learned) ;;
		*) if [ -f "$dir/resume.md" ]; then next=/b-resume; fi ;;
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
done
