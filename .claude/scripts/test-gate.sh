#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: test-gate.sh <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*)
		echo "✗ /baozi-handover cannot run." >&2
		echo >&2
		echo "Task name must not contain '/' or '..': $2" >&2
		exit 2
		;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REPORT="$PROJECT/knowledge-base/tasks/$2/test-report.md"
PLAN="$PROJECT/knowledge-base/tasks/$2/plan.md"
PARSE="$CLAUDE_DIR/scripts/doc-parse.awk"

if [ ! -f "$REPORT" ]; then
	if reason=$(sh "$CLAUDE_DIR/scripts/task-step.sh" "$PROJECT" "$2" test 2>/dev/null); then
		echo "✓ The test step is skipped by the user: $reason"
		exit 0
	fi
	echo "✗ /baozi-handover cannot run." >&2
	echo >&2
	echo "This task has no test-report.md." >&2
	echo >&2
	echo "Why this is blocked: work nobody tested reaches the client as a guess." >&2
	echo >&2
	echo "  → /baozi-test" >&2
	exit 1
fi

problems=""
waivable=0
stale_seen=0
add() {
	problems="$problems  ✗ $1
"
}

ungroup() {
	sed -e ':a' \
		-e 's/\([0-9]\)[,_ ]\([0-9][0-9][0-9]\)\([^0-9]\)/\1\2\3/' \
		-e 's/\([0-9]\)[,_ ]\([0-9][0-9][0-9]\)$/\1\2/' \
		-e 'ta'
}

status=$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$2" test)
run=$(awk -v part=field -v name="Tests run" -f "$PARSE" "$REPORT" | ungroup)
waived=$(grep -E '^Waived:[[:space:]]*[^[:space:]]' "$REPORT" | head -n 1 || true)

case "$status" in
Pass) ;;
"Not applicable")
	[ -n "$waived" ] || { waivable=1; add "status is Not applicable, and no Waived: line gives the user's reason to ship without tests"; } ;;
*)	add "status is ${status:-(none)}, not Pass" ;;
esac

case "$run" in
''|*[!0-9]*)
	[ -n "$waived" ] || { waivable=1; add "the header records no Tests run count"; } ;;
*)
	[ "$run" -gt 0 ] || [ -n "$waived" ] \
		|| { waivable=1; add "the run executed 0 tests, and no Waived: line gives the user's reason"; } ;;
esac

# A refactor keeps behaviour, so it keeps every test it started with.
kind=""
[ -f "$PLAN" ] && kind=$(awk -v part=field -v name=Kind -f "$PARSE" "$PLAN")
if [ "$kind" = refactor ]; then
	baseline=$(awk -v part=section -v name=Baseline -f "$PARSE" "$REPORT" | ungroup |
		sed -n 's/.*Tests run[^0-9]*\([0-9][0-9]*\).*/\1/p' | head -n 1)
	if [ -z "$baseline" ]; then
		add "plan.md's Kind is refactor, and ## Baseline records no Tests run count from before the change"
	else
		case "$run" in
		''|*[!0-9]*) ;;
		*)
			if [ "$run" -lt "$baseline" ]; then
				replacement_rows=$(awk -v part=section -v name="Replaced tests" -f "$PARSE" "$PLAN" |
					awk -F ' -> ' '/^- Waived: / { old=$1; sub(/^- Waived: /, "", old); if (old != "" && NF == 2 && $2 != "" && $2 !~ /^(TODO|TBD|____)$/) print old "\t" $2 }')
				replacements=$(printf '%s\n' "$replacement_rows" |
					awk -F '\t' 'NF == 2 && $1 != "" { print $1 }' |
					sort -u | wc -l | tr -d ' ')
				while IFS='	' read -r old replacement; do
					[ -n "$old" ] || continue
					replacement_path=${replacement%%::*}
					replacement_path=$(printf '%s\n' "$replacement_path" |
						sed 's/^[[:space:]`]*//; s/[[:space:]`]*$//')
					[ -f "$PROJECT/$replacement_path" ] ||
						add "plan.md's ## Replaced tests names replacement test $replacement_path, but that file does not exist"
				done <<REPLACEMENTS
$replacement_rows
REPLACEMENTS
				[ "$replacements" -ge "$((baseline - run))" ] ||
					add "the refactor runs $run tests, fewer than the $baseline in its Baseline, and plan.md's ## Replaced tests names only $replacements Waived deleted tests with replacements"
			fi
			;;
		esac
	fi
fi

# A fix proves its new test caught the bug: the same test failed on the base
# commit.
if [ "$kind" = fix ]; then
	base_failed=$(awk -v part=section -v name="Base run" -f "$PARSE" "$REPORT" | ungroup |
		sed -n 's/.*Failed[^0-9]*\([0-9][0-9]*\).*/\1/p' | head -n 1)
	[ "${base_failed:-0}" -gt 0 ] \
		|| add "plan.md's Kind is fix, and ## Base run records no test failing on the base commit"
fi

if [ "$kind" = perf ]; then
	measured=$(awk -v part=section -v name=Measurement -f "$PARSE" "$REPORT")
	reading() {
		printf '%s\n' "$measured" | ungroup |
			sed -n "s/^$1[^0-9]*\([0-9][0-9.]*\)\`* from \`\([^\`]*\)\`.*/\1|\2/p" |
			head -n 1
	}
	before=$(reading Before)
	after=$(reading After)
	if [ -z "$before" ] || [ -z "$after" ]; then
		add "plan.md's Kind is perf, and ## Measurement lacks a Before or an After number"
	elif [ "${before#*|}" != "${after#*|}" ]; then
		add "the Before and After numbers in ## Measurement came from different commands"
	fi
fi

if [ "$kind" = visual-parity ]; then
	diffs=$(awk -v part=section -v name="Visual diff" -f "$PARSE" "$REPORT" | ungroup |
		sed -n 's/^[-*][[:space:]]*\(.*\):[^:]*[^0-9]\([0-9][0-9]*\)`* differing pixels.*/\2\t\1/p')
	if [ -z "$diffs" ]; then
		add "plan.md's Kind is visual-parity, and ## Visual diff records no screen"
	else
		while IFS='	' read -r n screen; do
			[ "$n" -eq 0 ] || add "$screen differs from the base commit by $n pixels"
		done <<DIFFS
$diffs
DIFFS
	fi
fi

if [ -f "$PLAN" ]; then
	listed=$(awk -v part=section -v name="Features to verify" -f "$PARSE" "$PLAN")
	if [ -n "$listed" ]; then
		lc_rc=0
		lc_out=$(sh "$CLAUDE_DIR/scripts/live-check.sh" check "$PROJECT" "$2" 2>&1) || lc_rc=$?
		case $lc_rc in
		0|3) ;;
		1)
			while IFS= read -r line; do
				[ -z "$line" ] || add "$line"
			done <<LC
$lc_out
LC
			;;
		*) add "live-check.sh check failed: $lc_out" ;;
		esac
	fi
fi

# diff-scope.sh leaves knowledge-base/ out, so writing review.md does not make
# the report stale.
ERR=$(mktemp)
trap 'rm -f "$ERR"' EXIT
scope_rc=0
paths=$(sh "$CLAUDE_DIR/scripts/diff-scope.sh" "$PROJECT" "$2" 2>"$ERR") || scope_rc=$?
case $scope_rc in
0|3)
	PAGES=$(sh "$CLAUDE_DIR/scripts/pages-config.sh" "$PROJECT" dir)
	PAGES=${PAGES%/}
	# A deleted path has no mtime of its own, so the nearest directory still there
	# stands in for it.
	stale=$(cd "$PROJECT" && printf '%s\n' "$paths" | while IFS= read -r p; do
		[ -n "$p" ] || continue
		case "$p" in
		"$PAGES"/*) continue ;;
		esac
		at=$p
		while [ ! -e "$at" ] && [ "$at" != . ]; do at=$(dirname -- "$at"); done
		[ -n "$(find "./$at" -prune -newer "$REPORT")" ] && printf '%s\n' "$p"
	done || true)
	while IFS= read -r p; do
		[ -z "$p" ] || { stale_seen=1; add "changed after the report: $p"; }
	done <<EOF
$stale
EOF
	;;
esac

if [ -n "$problems" ]; then
	echo "✗ /baozi-handover cannot run."
	echo
	echo "test-report.md does not show a passing run of the code as it stands:"
	printf '%s' "$problems"
	sh "$CLAUDE_DIR/scripts/task-step.sh" --note "$PROJECT" "$2" test
	echo
	if [ "$waivable" = 1 ]; then
		echo "A project with no tests ships only when the user says so, recorded as"
		echo "a \`Waived: <reason>\` line in test-report.md."
		echo
	fi
	if [ "$stale_seen" = 1 ]; then
		echo "The code changed after the report, so run /baozi-test again to test it"
		echo "as it stands."
		echo
	fi
	echo "Why this is blocked: a report that failed, ran nothing, or predates the"
	echo "last change says nothing about the code the client receives."
	echo
	echo "  → /baozi-test"
	exit 1
fi

if [ "$scope_rc" != 0 ]; then
	echo "✗ /baozi-handover cannot run."
	echo
	cat "$ERR"
	exit 3
fi

exit 0
