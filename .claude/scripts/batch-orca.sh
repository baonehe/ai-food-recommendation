#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
  batch-orca.sh prepare <batch-dir> <task>        worktree, inputs, marker, and agent
  batch-orca.sh route <batch-dir> <task> <action> select the action's role
  batch-orca.sh status <batch-dir> <task>         working, idle, blocked, unknown, or missing
  batch-orca.sh prompt <batch-dir> <task> <text>  submit, and wait until the turn starts
  batch-orca.sh clear <batch-dir> <task>          reset Claude context before the next action
  batch-orca.sh stop <batch-dir> <task>           end the current turn, keep the session
  batch-orca.sh supervisor <batch-dir>            open the supervisor terminal and start its loop
EOF
	exit 2
}

[ $# -ge 2 ] || usage
CMD=$1
BDIR=$2
shift 2
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STORE="$SCRIPTS/batch-store.sh"

command -v orca >/dev/null 2>&1 || { echo "✗ orca is not installed" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "✗ jq is not installed" >&2; exit 1; }

get() { sh "$STORE" get "$BDIR" "$1" "$2"; }
put() { _p_rec=$1; shift; sh "$STORE" set "$BDIR" "$_p_rec" "$@"; }
log() { printf '%s %s\n' "$(date '+%F %T')" "$2" >> "$BDIR/log/$1.log"; }

terminal_alive() {
	[ -n "$1" ] && orca terminal show --terminal "$1" --json >/dev/null 2>&1
}

agent_state() {
	orca worktree ps --limit 200 --json 2>/dev/null |
		jq -r --arg k "$1" '[.result.worktrees[]?.agents[]? | select(.paneKey == $k) | .state][0] // empty' 2>/dev/null || true
}

status_of() {
	_pane=$(get "$1" pane)
	_key=$(get "$1" pane_key)
	_state=""
	[ -z "$_key" ] || _state=$(agent_state "$_key")
	case "$_state" in
	working) echo working ;;
	done) echo idle ;;
	waiting) echo blocked ;;
	'')
		if terminal_alive "$_pane"; then echo unknown; else echo missing; fi
		;;
	*) echo unknown ;;
	esac
}

branch_worktree() {
	git -C "$1" worktree list --porcelain | awk -v b="refs/heads/$2" '
		/^worktree / { p = substr($0, 10) }
		$0 == "branch " b { print p; exit }'
}

create_worktree() {
	if ! _out=$(orca worktree create --repo "path:$project" --name "$1" --base-branch "$2" --no-parent --json 2>&1); then
		_left=$(branch_worktree "$project" "$1")
		[ -z "$_left" ] || orca worktree rm --worktree "path:$_left" --force --json >/dev/null 2>&1 || true
		echo "✗ orca worktree create failed: $_out" >&2
		exit 1
	fi
	_got=$(printf '%s' "$_out" | jq -r '.result.worktree.branch // empty')
	if [ "$_got" != "refs/heads/$1" ]; then
		echo "✗ Orca created branch ${_got#refs/heads/}, not $1" >&2
		exit 1
	fi
	printf '%s' "$_out" | jq -er '.result.worktree.path'
}

prepare() {
	task=$1
	project=$(get batch project)
	prefix=$(get batch branch_prefix)
	case "$prefix" in
	*/*)
		echo "✗ branch_prefix $prefix holds a /, which Orca turns into - in the branch name. Set a prefix without / in .claude/batch.yml" >&2
		exit 1
		;;
	esac
	branch="${prefix}${task}"

	existing=$(branch_worktree "$project" "$branch")
	if [ -n "$existing" ] && [ -d "$existing" ]; then
		wt=$existing
		log "$task" "reused worktree $wt"
	elif git -C "$project" rev-parse -q --verify "refs/heads/$branch" >/dev/null; then
		wt=$(create_worktree "$branch" "$branch")
		log "$task" "restored worktree $wt on existing $branch"
	else
		base=$(get batch base)
		if [ -n "$(get "$task" after)" ]; then
			target=$(get batch target)
			git -C "$project" fetch -q origin "$target"
			base=$(git -C "$project" rev-parse "origin/$target")
		fi
		wt=$(create_worktree "$branch" "$base")
		log "$task" "created worktree $wt on $branch from $base"
		put "$task" "base=$base"
	fi

	copied=""
	for part in .claude knowledge-base "knowledge-base/tasks/$task"; do
		if [ ! -e "$wt/$part" ] && [ -e "$project/$part" ]; then
			mkdir -p "$(dirname -- "$wt/$part")"
			cp -R "$project/$part" "$wt/$part"
			copied="$copied $part"
		fi
	done
	[ -z "$copied" ] || log "$task" "copied from the main checkout:$copied"

	sh "$STORE" mark "$wt" "$BDIR" "$task"
	put "$task" "worktree=$wt" "branch=$branch"

	rows=$(sh "$wt/.claude/scripts/plan-agents.sh" "$wt" "$task")
	roles=$(printf '%s\n' "$rows" | cut -f1 | paste -sd ' ' -)
	first=${roles%% *}
	if [ -z "$(get "$task" agents)" ]; then
		put "$task" "pane_$first=$(get "$task" pane)" "pane_key_$first=$(get "$task" pane_key)"
	fi
	put "$task" "agents=$roles"
	kind=$(get batch kind)
	kind=${kind:-claude}
	case "$kind" in
	codex) args=$(get batch codex_args) ;;
	*) args=$(get batch agent_args) ;;
	esac
	root=""
	while IFS="$(printf '\t')" read -r role mode; do
		pane=$(get "$task" "pane_$role")
		if terminal_alive "$pane"; then
			log "$task" "$role already running in $pane"
		else
			title="$task $role"
			[ "$role" != session ] || title=$task
			if [ "$mode" = pane ] && [ -n "$root" ]; then
				if ! out=$(orca terminal split --terminal "$root" --direction horizontal --command "$kind${args:+ $args}" --json 2>&1); then
					echo "✗ orca terminal split failed: $out" >&2
					exit 1
				fi
				pane=$(printf '%s' "$out" | jq -er '.result.split.handle')
				key=$(printf '%s' "$out" | jq -er '.result.split.tabId + ":" + .result.split.leafId')
			else
				if ! out=$(orca terminal create --worktree "path:$wt" --title "$title" --command "$kind${args:+ $args}" --json 2>&1); then
					echo "✗ orca terminal create failed: $out" >&2
					exit 1
				fi
				pane=$(printf '%s' "$out" | jq -er '.result.terminal.handle')
				key=$(printf '%s' "$out" | jq -er '.result.terminal.paneKey')
			fi
			put "$task" "pane_$role=$pane" "pane_key_$role=$key"
			if [ "$mode" = pane ]; then
				orca terminal set-pane-title --terminal "$pane" --title "$title" --json >/dev/null
			fi
			if orca terminal wait --terminal "$pane" --for tui-idle --timeout-ms 60000 --json >/dev/null 2>&1; then
				log "$task" "started $role in $pane"
			else
				log "$task" "$role started in $pane but waits for input"
			fi
		fi
		[ -n "$root" ] || root=$pane
	done <<AGENTS
$rows
AGENTS
	active=$(get "$task" active_role)
	case " $roles " in
	*" $active "*) [ -n "$active" ] || active=$first ;;
	*) active=$first ;;
	esac
	put "$task" "active_role=$active" "pane=$(get "$task" "pane_$active")" "pane_key=$(get "$task" "pane_key_$active")"
}

route() {
	case "$2" in
	/b-implement | /b-implement-debug | /b-implement-review-fix | fix-ci | fix-review) role=coder ;;
	/b-test) role=tester ;;
	/b-review) role=reviewer ;;
	/b-ship | publish) role=shipper ;;
	*) role=session ;;
	esac
	roles=$(get "$1" agents)
	[ -n "$roles" ] || return 0
	case " $roles " in
	*" $role "*) ;;
	*) role=${roles%% *} ;;
	esac
	put "$1" "active_role=$role" "pane=$(get "$1" "pane_$role")" "pane_key=$(get "$1" "pane_key_$role")"
}

send() {
	_pane=$(get "$1" pane)
	shift
	orca terminal send --terminal "$_pane" "$@" --json 2>/dev/null | jq -e '.result.send.accepted == true' >/dev/null
}

case "$CMD" in
route)
	[ $# -eq 2 ] || usage
	route "$1" "$2"
	;;
prepare)
	[ $# -eq 1 ] || usage
	prepare "$1"
	;;
status)
	[ $# -eq 1 ] || usage
	status_of "$1"
	;;
prompt)
	[ $# -eq 2 ] || usage
	send "$1" --text "$2" --enter --wait-submit 30
	log "$1" "prompted: $2"
	;;
clear)
	[ $# -eq 1 ] || usage
	[ "$(get batch kind)" != codex ] || exit 0
	send "$1" --text /clear --enter
	sleep 2
	;;
stop)
	[ $# -eq 1 ] || usage
	send "$1" --text "$(printf '\033')"
	log "$1" "stopped the current turn"
	;;
supervisor)
	[ $# -eq 0 ] || usage
	[ -n "${ORCA_TERMINAL_HANDLE:-}" ] || { echo "✗ not inside an Orca terminal" >&2; exit 1; }
	project=$(get batch project)
	id=$(get batch id)
	pane=$(orca terminal create --worktree "path:$project" --title "baoos-batch $id" \
		--command "BAOOS_HOME='${BAOOS_HOME:-${HOME:-}/.baoos}' sh .claude/scripts/batch-runner.sh run '$BDIR'" --json |
		jq -er '.result.terminal.handle')
	sh "$STORE" set "$BDIR" batch "supervisor_pane=$pane"
	printf '%s\n' "$pane"
	;;
*)
	usage
	;;
esac
