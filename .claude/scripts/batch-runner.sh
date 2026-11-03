#!/bin/sh
# The loop never edits project files.
set -eu

usage() {
	cat >&2 <<'EOF'
  batch-runner.sh init [--dry-run] [--kind claude|codex] <project-dir> <batch-id> <target|-> <limit|-> <task>...
  batch-runner.sh tick <batch-dir>     one reconciliation pass over every task
  batch-runner.sh run <batch-dir>      tick until every task is final, or stopped
  batch-runner.sh report <batch-dir>   print the batch table
  batch-runner.sh stop <batch-dir>     ask a running loop to exit after its tick
EOF
	exit 2
}

[ $# -ge 2 ] || usage
CMD=$1
shift
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STORE="$SCRIPTS/batch-store.sh"
ORCA="$SCRIPTS/batch-orca.sh"
NEXT=${BAOOS_BATCH_NEXT:-$SCRIPTS/batch-next.sh}

# Only these stages hold one of the batch's `limit` slots.
WORKING="preparing local publishing fixing_ci fixing_review"

stage_of() {
	case "$1" in
	/b-*) echo local ;;
	prepare) echo preparing ;;
	publish) echo publishing ;;
	fix-ci) echo fixing_ci ;;
	fix-review) echo fixing_review ;;
	wait-dependency) echo waiting_dependency ;;
	wait-ci) echo waiting_ci ;;
	wait-review) echo waiting_review ;;
	wait-approval) echo waiting_approval ;;
	wait-provider) echo waiting_provider ;;
	ready | merged | blocked | cancelled) echo "$1" ;;
	*) echo blocked ;;
	esac
}

is_working() {
	case " $WORKING " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

blocked_by() {
	sed -n 's/^Blocked by:[[:space:]]*//p' "$1/knowledge-base/tasks/$2/requirement.md" 2>/dev/null |
		head -n 1 | tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | sed '/^$/d'
}

init() {
	dry=0
	kind=""
	kind_given=0
	while [ $# -gt 0 ]; do
		case "$1" in
		--dry-run) dry=1; shift ;;
		--kind) [ $# -ge 2 ] || usage; kind=$2; kind_given=1; shift 2 ;;
		-*) usage ;;
		*) break ;;
		esac
	done
	[ $# -ge 5 ] || usage
	project=$(CDPATH= cd -- "$1" && pwd)
	id=$2
	target=$3
	limit=$4
	shift 4

	cfg() { sh "$SCRIPTS/batch-config.sh" "$project" "$1"; }
	[ "$kind_given" = 1 ] || kind=$(cfg kind)
	case "$kind" in
	claude | codex) ;;
	*) echo "✗ kind must be claude or codex: $kind" >&2; exit 1 ;;
	esac
	[ "$target" != - ] || target=$(cfg target)
	if [ -z "$target" ]; then
		target=$(git -C "$project" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
		[ -n "$target" ] || target=main
	fi
	[ "$limit" != - ] || limit=$(cfg limit)
	case "$limit" in
	'' | *[!0-9]*) echo "✗ limit must be a number from 1 to 10: $limit" >&2; exit 1 ;;
	esac
	[ "$limit" -ge 1 ] && [ "$limit" -le 10 ] || { echo "✗ limit must be from 1 to 10: $limit" >&2; exit 1; }

	listing=$(sh "$SCRIPTS/task-list.sh" "$project")
	bad=""
	seen=""
	for t in "$@"; do
		state=$(printf '%s\n' "$listing" | awk -F'\t' -v t="$t" '$1 == t { print $2 }')
		case "$state" in
		planned) ;;
		blocked)
			for dep in $(blocked_by "$project" "$t"); do
				[ -f "$project/knowledge-base/tasks/$dep/summary.md" ] && continue
				case " $seen " in *" $dep "*) ;; *) bad="$bad
  $t: Blocked by $dep must be earlier in this batch" ;; esac
			done
			;;
		*) bad="$bad
  $t: ${state:-no such task}" ;;
		esac
		seen="$seen $t"
	done
	if [ -n "$bad" ]; then
		echo "✗ every task in a batch must be planned:$bad" >&2
		exit 1
	fi
	dup=$(printf '%s\n' "$@" | LC_ALL=C sort | uniq -d)
	[ -z "$dup" ] || { echo "✗ named twice: $dup" >&2; exit 1; }

	ok=1
	rows=$(sh "$SCRIPTS/batch-preflight.sh" "$project" "$target" "$@") || ok=0
	if [ "$dry" = 1 ]; then
		printf '%s\n' "$rows"
		[ "$ok" = 1 ] || exit 1
		printf 'Target: origin/%s at %s\n' "$target" "$(git -C "$project" rev-parse --short "origin/$target")"
		printf 'Limit: %s\n' "$limit"
		earlier=""
		for t in "$@"; do
			printf 'Branch %s: %s%s\n' "$t" "$(cfg branch_prefix)" "$t"
			after=""
			for e in $earlier; do
				if ! sh "$SCRIPTS/scope-overlap.sh" "$project" "$e" "$t" >/dev/null 2>&1 ||
					blocked_by "$project" "$t" | grep -Fxq "$e"; then
					after="${after:+$after,}$e"
				fi
			done
			[ -z "$after" ] || printf 'Wait %s: after %s\n' "$t" "$after"
			earlier="$earlier $t"
		done
		exit 0
	fi
	if [ "$ok" = 0 ]; then
		echo "✗ preflight failed:" >&2
		printf '%s\n' "$rows" | awk -F'\t' '$3 == "fail" { print "  " $1 " " $2 ": " $4 }' >&2
		exit 1
	fi

	git -C "$project" fetch -q origin "$target" || { echo "✗ cannot fetch origin/$target" >&2; exit 1; }
	base=$(git -C "$project" rev-parse "origin/$target")

	bdir=$(sh "$STORE" new "$project" "$id")
	sh "$STORE" set "$bdir" batch "target=$target" "base=$base" "limit=$limit" \
		"max_repairs=$(cfg max_repairs)" "poll_seconds=$(cfg poll_seconds)" \
		"ci_timeout_minutes=$(cfg ci_timeout_minutes)" "require_ci=$(cfg require_ci)" \
		"branch_prefix=$(cfg branch_prefix)" "kind=$kind" "agent_args=$(cfg agent_args)" "codex_args=$(cfg codex_args)" \
		"provider=$(cfg provider)" \
		"created=$(date '+%F %T')" "tasks=$*"

	earlier=""
	for t in "$@"; do
		sh "$STORE" add "$bdir" "$t"
		after=""
		for e in $earlier; do
			if ! sh "$SCRIPTS/scope-overlap.sh" "$project" "$e" "$t" >/dev/null 2>&1 ||
				blocked_by "$project" "$t" | grep -Fxq "$e"; then
				after="${after:+$after,}$e"
			fi
		done
		[ -z "$after" ] || sh "$STORE" set "$bdir" "$t" "after=$after"
		earlier="$earlier $t"
	done
	printf '%s\n' "$bdir"
}

tick() {
	bdir=$1
	get() { sh "$STORE" get "$bdir" "$1" "$2"; }
	limit=$(get batch limit)

	busy=0
	for t in $(sh "$STORE" tasks "$bdir"); do
		is_working "$(get "$t" stage)" && busy=$((busy + 1))
	done

	for t in $(sh "$STORE" tasks "$bdir"); do
		prev=$(get "$t" stage)
		[ "$prev" != merged ] || continue
		out=$(sh "$NEXT" "$bdir" "$t" 2>&1) || out="blocked	batch-next.sh failed: $out"
		action=$(printf '%s' "$out" | cut -f1)
		reason=$(printf '%s' "$out" | cut -f2-)
		stage=$(stage_of "$action")
		note=""

		holds=0
		is_working "$prev" && holds=1
		take_slot() {
			[ "$holds" = 1 ] && return 0
			[ "$busy" -lt "$limit" ] || return 1
			busy=$((busy + 1))
			holds=1
		}

		case "$action" in
		prepare)
			if take_slot; then
				if ! err=$(sh "$ORCA" prepare "$bdir" "$t" 2>&1 >/dev/null); then
					sh "$STORE" block "$bdir" "$t" "prepare failed: $err"
					stage=blocked
					reason="prepare failed: $err"
				fi
			else
				stage=queued
				reason="waiting for a free slot"
			fi
			;;
		/b-* | publish | fix-ci | fix-review)
			hs=$(sh "$ORCA" status "$bdir" "$t")
			case "$hs" in
			idle | missing)
				sh "$ORCA" route "$bdir" "$t" "$action"
				hs=$(sh "$ORCA" status "$bdir" "$t")
				;;
			esac
			case "$hs" in
			working)
				note="session working"
				;;
			blocked | unknown)
				note="waiting for you in pane $(get "$t" pane)"
				;;
			missing)
				if take_slot && sh "$ORCA" prepare "$bdir" "$t" >/dev/null 2>&1; then
					note="session restarted"
				else
					stage=queued
					reason="waiting for a free slot"
				fi
				;;
			*)
				if ! take_slot; then
					stage=queued
					reason="waiting for a free slot"
				else
					# A session that keeps ending without recording a result
					# would otherwise be prompted forever.
					key="$action $(sh "$STORE" print "$(get "$t" worktree)" "$t")"
					n=1
					[ "$(get "$t" last_dispatch)" != "$key" ] || n=$(($(get "$t" dispatches) + 1))
					if [ "$n" -gt 2 ]; then
						sh "$STORE" block "$bdir" "$t" "the session ended $action twice without recording a result"
						stage=blocked
						reason="the session ended $action twice without recording a result"
					else
						sh "$STORE" set "$bdir" "$t" "last_dispatch=$key" "dispatches=$n"
						sh "$ORCA" clear "$bdir" "$t" || true
						prompt="/b-run-task $t"
						if [ "$(get batch kind)" = codex ]; then
							case "$action" in
							/b-*) instructions=".claude/commands/${action#/}.md" ;;
							publish) instructions=.claude/commands/b-publish.md ;;
							fix-ci) instructions=.claude/skills/bao-fix-ci/SKILL.md ;;
							fix-review) instructions='.claude/commands/b-run-task.md under Review threads' ;;
							esac
							prompt="Read .claude/CLAUDE.md and .claude/commands/b-run-task.md. Follow the batch command for task $t, performing only ${action#/}. Its instructions are in $instructions. Batch reason: $reason"
						fi
						if sh "$ORCA" prompt "$bdir" "$t" "$prompt" 2>/dev/null; then
							note="prompted"
						else
							note="prompt not accepted; retried next tick"
						fi
					fi
				fi
				;;
			esac
			;;
		ready)
			sh "$STORE" set "$bdir" "$t" "verified=${reason##* }"
			;;
		blocked | cancelled)
			# A pause or cancel lands mid-turn, and the turn runs on until stopped.
			if is_working "$prev" && [ "$(sh "$ORCA" status "$bdir" "$t")" = working ]; then
				note="stopping after $(get "$t" last_dispatch | cut -d' ' -f1)"
			fi
			;;
		esac

		if [ "$holds" = 1 ] && ! is_working "$stage"; then
			busy=$((busy - 1))
		fi
		sh "$STORE" set "$bdir" "$t" "stage=$stage" "reason=$reason" "note=$note" "updated=$(date '+%F %T')"
	done
}

report() {
	bdir=$1
	get() { sh "$STORE" get "$bdir" "$1" "$2"; }
	base=$(get batch base)
	printf 'Batch %s · target %s @ %s · limit %s\n\n' "$(get batch id)" "$(get batch target)" \
		"$(printf '%s' "$base" | cut -c1-7)" "$(get batch limit)"
	printf '| Task | Stage | MR | Verified | Reason |\n| --- | --- | --- | --- | --- |\n'
	for t in $(sh "$STORE" tasks "$bdir"); do
		mr=$(get "$t" mr_url)
		[ -n "$mr" ] || mr=-
		ver=$(get "$t" verified)
		stage=$(get "$t" stage)
		[ "$stage" = ready ] || ver=""
		reason=$(get "$t" reason)
		note=$(get "$t" note)
		[ -z "$note" ] || reason="${reason:+$reason; }$note"
		printf '| %s | %s | %s | %s | %s |\n' "$t" "$stage" "$mr" "$(printf '%s' "${ver:--}" | cut -c1-7)" \
			"$(printf '%s' "$reason" | sed 's/|/\\|/g')"
	done

	decisions=""
	for t in $(sh "$STORE" tasks "$bdir"); do
		blocked=$(get "$t" blocked)
		case "$blocked" in
		"question: "*) ;;
		*) continue ;;
		esac
		decisions="$decisions
- $t: ${blocked#question: }"
		i=1
		while [ "$i" -le "$(get "$t" options | sed 's/^$/0/')" ]; do
			decisions="$decisions
  - Option $i: $(get "$t" "option$i")"
			i=$((i + 1))
		done
		ds=$(get "$t" diffstat)
		[ -z "$ds" ] || decisions="$decisions
  - Diff: $ds"
	done
	[ -z "$decisions" ] || printf '\n**Decisions**\n%s\n' "$decisions"
}

all_final() {
	for t in $(sh "$STORE" tasks "$1"); do
		case "$(sh "$STORE" get "$1" "$t" stage)" in
		ready | merged | blocked | cancelled) ;;
		*) return 1 ;;
		esac
	done
}

run() {
	bdir=$1
	sh "$STORE" lock "$bdir" $$ || exit 1
	trap 'sh "$STORE" unlock "$bdir"' EXIT
	trap 'exit 130' INT TERM
	rm -f "$bdir/stop"
	poll=$(sh "$STORE" get "$bdir" batch poll_seconds)
	while :; do
		tick "$bdir"
		report "$bdir" > "$bdir/report.md"
		clear 2>/dev/null || true
		cat "$bdir/report.md"
		if [ -f "$bdir/stop" ]; then
			rm -f "$bdir/stop"
			echo "Stopped. Sessions and worktrees are left as they are."
			break
		fi
		if all_final "$bdir"; then
			echo "Every task is ready, merged, blocked, or cancelled. Resume a blocked task with /b-batch resume."
			break
		fi
		sleep "${poll:-60}"
	done
}

case "$CMD" in
init) init "$@" ;;
tick) [ $# -eq 1 ] || usage; tick "$1" ;;
run) [ $# -eq 1 ] || usage; run "$1" ;;
report) [ $# -eq 1 ] || usage; report "$1" ;;
stop) [ $# -eq 1 ] || usage; touch "$1/stop" ;;
*) usage ;;
esac
