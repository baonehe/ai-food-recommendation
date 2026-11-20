#!/bin/sh
set -eu

SUM=0
if [ "${1:-}" = --requirement-sum ]; then SUM=1; shift; fi

[ $# -eq 2 ] || { echo "usage: plan-gate.sh [--requirement-sum] <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*)
		echo "✗ /baozi-implement cannot run." >&2
		echo >&2
		echo "Task name must not contain '/' or '..': $2" >&2
		exit 2
		;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
PLAN="$PROJECT/knowledge-base/tasks/$2/plan.md"
REQ="$PROJECT/knowledge-base/tasks/$2/requirement.md"

# On hold: lines and blank lines are left out, because pausing a task does not
# change what it asks for.
requirement_sum() {
	grep -Ev '^On hold:|^[[:space:]]*$' "$REQ" | cksum | awk '{ print $1, $2 }'
}

if [ "$SUM" = 1 ]; then
	if [ ! -f "$REQ" ]; then
		echo "✗ this task has no requirement.md: $2" >&2
		echo >&2
		echo "  → /baozi-task" >&2
		exit 1
	fi
	requirement_sum
	exit 0
fi

if [ ! -f "$PLAN" ]; then
	if reason=$(sh "$CLAUDE_DIR/scripts/task-step.sh" "$PROJECT" "$2" plan 2>/dev/null); then
		echo "✓ The plan step is skipped by the user: $reason"
		exit 0
	fi
	echo "✗ /baozi-implement cannot run." >&2
	echo >&2
	echo "This task has no plan.md." >&2
	echo >&2
	echo "  → /baozi-plan" >&2
	exit 1
fi

# A plan with no H1 or no callout under it fails closed and reports "(none)".
status=$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$2" plan)

if [ "$status" != Approved ]; then
	echo "✗ /baozi-implement cannot run."
	echo
	printf 'plan.md status is %s, not Approved.\n' "${status:-(none)}"
	sh "$CLAUDE_DIR/scripts/task-step.sh" --note "$PROJECT" "$2" plan
	echo
	echo "Why this is blocked: the file scope in plan.md is a promise the user"
	echo "agreed to. Building against a plan nobody approved skips that agreement."
	echo
	echo "  → /baozi-plan"
	exit 1
fi

field()   { awk -v part=field -v name="$1" -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$PLAN"; }
section() { awk -v part=section -v name="$1" -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$PLAN"; }

problems=""
add() {
	problems="$problems  ✗ $1
"
}

kind=$(field Kind)
case "$kind" in
feature|fix|refactor|hotfix|perf|visual-parity) ;;
*) add "Kind is ${kind:-missing}, not feature, fix, refactor, hotfix, perf, or visual-parity" ;;
esac

if [ "$kind" = perf ] && [ -z "$(section Measurement)" ]; then
	add "## Measurement is empty: name the command that measures the slowness, and the number it must reach"
fi

if [ "$kind" = visual-parity ] && [ -z "$(section Screens)" ]; then
	add "## Screens is empty: list each screen and viewport size that must look the same"
fi

[ -n "$(section 'Blast radius')" ] \
	|| add "## Blast radius is empty: name what outside the scope depends on this change, or write None: and why"

# A plan approved before the template had this heading has no such
# section, and is not refused for it mid-build.
if grep -q '^## Patterns to mirror[[:space:]]*$' "$PLAN" && [ -z "$(section 'Patterns to mirror')" ]; then
	add "## Patterns to mirror is empty: name the code this change should look like as path:lines, or write None: and why"
fi

if grep -q '^## Answered up front[[:space:]]*$' "$PLAN"; then
	answers=$(section 'Answered up front')
	if printf '%s\n' "$answers" | grep -q '^- Unused code:'; then
		unused=$(printf '%s\n' "$answers" | sed -n 's/^- Unused code:[[:space:]]*//p' | head -n 1)
		case "$unused" in
		delete|keep) ;;
		*) add "## Answered up front: Unused code must be delete or keep" ;;
		esac
	fi
	tests=$(printf '%s\n' "$answers" | sed -n 's/^- Tests:[[:space:]]*//p' | head -n 1)
	waived=$(printf '%s\n' "$answers" | sed -n 's/^- Waived:[[:space:]]*//p' | head -n 1)
	[ -n "$tests" ] || [ -n "$waived" ] || add "## Answered up front: Tests needs the full-suite command, or Waived needs the user's reason"
	if printf '%s\n' "$answers" | grep -q '^- Base:'; then
		base=$(printf '%s\n' "$answers" | sed -n 's/^- Base:[[:space:]]*//p' | head -n 1)
		[ -n "$base" ] || add "## Answered up front: Base is empty"
	fi
	if printf '%s\n' "$answers" | grep -q '^- Questions the build may raise:'; then
		questions=$(printf '%s\n' "$answers" | sed -n 's/^- Questions the build may raise:[[:space:]]*//p' | head -n 1)
		if [ -z "$questions" ] || printf '%s\n' "$questions" | grep -q '^None:[[:space:]]*$'; then
			add "## Answered up front: Questions the build may raise needs an answer or None: with a reason"
		fi
	fi
fi

# A hotfix skips /baozi-task and /baozi-plan, so its plan is held to more.
if [ "$kind" = hotfix ]; then
	tests=0
	while IFS= read -r path; do
		[ -n "$path" ] || continue
		if sh "$CLAUDE_DIR/scripts/test-path.sh" "$path"; then tests=$((tests + 1)); fi
	done <<EOF
$(sh "$CLAUDE_DIR/scripts/plan-files.sh" "$PROJECT" "$2" 2>/dev/null || true)
EOF
	[ "$tests" -gt 0 ] \
		|| add "a hotfix scope lists no test path: add the test that reproduces the bug"
fi

# /baozi-task and /baozi-plan write trusted or continuous when they approve without
# asking, and the text alone cannot prove the level, the size, and the map
# approval still allow it.
approver=$(field 'Approved by')
tab=$(printf '\t')

user_approved() {
	case "$(awk -v part=status -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$1")" in
	"[!SUCCESS] Approved" | "[!QUOTE] Superseded") ;;
	*) return 1 ;;
	esac
	[ -z "$(awk -v part=field -v name='Approved by' -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$1")" ]
}
case "$approver" in
trusted)
	level=$(sh "$CLAUDE_DIR/scripts/autonomy-level.sh" "$PROJECT")
	case "${level%%"$tab"*}" in
	trusted|continuous) ;;
	*) add "Approved by is trusted, but autonomy-level.sh says ${level%%"$tab"*}: ${level#*"$tab"}" ;;
	esac
	size=$(sh "$CLAUDE_DIR/scripts/task-size.sh" "$PROJECT" "$2" 2>/dev/null || true)
	tier=${size%%"$tab"*}
	case "$tier" in
	trivial|small) ;;
	*) add "Approved by is trusted, but task-size.sh says ${tier:-nothing}, and only a trivial or small plan is approved without asking" ;;
	esac
	;;
continuous)
	level=$(sh "$CLAUDE_DIR/scripts/autonomy-level.sh" "$PROJECT")
	[ "${level%%"$tab"*}" = continuous ] \
		|| add "Approved by is continuous, but autonomy-level.sh says ${level%%"$tab"*}: ${level#*"$tab"}"
	found=$(sh "$CLAUDE_DIR/scripts/continuous-approval.sh" "$PROJECT" "$2" 2>&1) \
		|| add "Approved by is continuous, but continuous-approval.sh says: $found"
	;;
flow)
	decides=$(sh "$CLAUDE_DIR/scripts/flow-config.sh" "$PROJECT" planner-decides 2>&1) || decides="invalid ($decides)"
	[ "$decides" = yes ] \
		|| add "Approved by is flow, but planner-decides in .claude/flow.yml is $decides, not yes"
	FIRST="$PROJECT/knowledge-base/tasks/$2/plan.v1.md"
	if [ ! -f "$FIRST" ]; then
		add "Approved by is flow, but there is no plan.v1.md the user approved"
	else
		user_approved "$FIRST" \
			|| add "Approved by is flow, but plan.v1.md is not a plan the user approved"
		baseline=plan.v1.md
		for version in $(cd "$PROJECT/knowledge-base/tasks/$2" && ls plan.v*.md 2>/dev/null |
			sed -n 's/^plan\.v\([0-9][0-9]*\)\.md$/\1 &/p' | sort -rn | cut -d' ' -f2); do
			if user_approved "$PROJECT/knowledge-base/tasks/$2/$version"; then baseline=$version; break; fi
		done
		before=$(sh "$CLAUDE_DIR/scripts/plan-files.sh" "$PROJECT" "$2" "$baseline" 2>/dev/null) || before=''
		PROGRESS="$PROJECT/knowledge-base/tasks/$2/progress.md"
		if [ -f "$PROGRESS" ]; then
			extended=$(awk '
				/^## / { inside = ($0 ~ /^## Scope changes[ \t]*$/); next }
				inside && /^- `[^`]+`: added to the scope after the fact\./ {
					sub(/^- `/, ""); sub(/`: added to the scope after the fact\..*$/, ""); print
				}' "$PROGRESS")
			before="$before
$extended"
		fi
		now=$(sh "$CLAUDE_DIR/scripts/plan-files.sh" "$PROJECT" "$2" 2>/dev/null) || now=''
		added=$(printf '%s\n' "$now" | BEFORE=$before awk '
			BEGIN { n = split(ENVIRON["BEFORE"], b, "\n"); for (i = 1; i <= n; i++) seen[b[i]] = 1 }
			$0 != "" && !($0 in seen) { printf "%s%s", sep, $0; sep = ", " }')
		[ -z "$added" ] \
			|| add "Approved by is flow, but plan.md adds $added to the scope of $baseline, which only the user approves"
	fi
	;;
'') ;;
*)
	add "Approved by is $approver, which plan-gate.sh does not know: remove the field for the user's own approval, or write trusted, continuous, or flow"
	;;
esac

recorded=$(field Requirement)
if [ ! -f "$REQ" ]; then
	add "this task has no requirement.md to check the plan against"
elif [ -z "$recorded" ] || [ "$recorded" = "{{REQUIREMENT}}" ]; then
	add "plan.md records no Requirement checksum"
elif [ "$recorded" != "$(requirement_sum)" ]; then
	add "requirement.md changed after this plan was approved"
fi

[ -z "$problems" ] && exit 0

echo "✗ /baozi-implement cannot run."
echo
echo "plan.md is Approved, but:"
printf '%s' "$problems"
echo
echo "Why this is blocked: an approval covers the plan as written against the"
echo "requirement as it stood. A plan that skips what its change can break, or"
echo "answers a requirement that has since changed, was never agreed to."
echo
echo "  → /baozi-plan"
exit 1
