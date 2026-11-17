#!/bin/sh
set -eu

usage() {
	echo "usage: orca-tabs.sh add <project-dir> <task> <role> <checkout> <branch> <handle> <tab-id>" >&2
	echo "       orca-tabs.sh remove <project-dir> <handle>" >&2
	echo "       orca-tabs.sh list <project-dir>" >&2
	echo "       orca-tabs.sh holder <project-dir> <checkout>" >&2
	echo "       orca-tabs.sh prune <project-dir>" >&2
	echo "       orca-tabs.sh ready <project-dir> <timeout-seconds> [<handle>...]" >&2
	echo "       orca-tabs.sh slots <project-dir> <checkout>" >&2
	echo "       orca-tabs.sh tab <project-dir> <checkout> <role>" >&2
	echo "       orca-tabs.sh set-tab <project-dir> <checkout> <role> <tab-id>" >&2
	echo "A task of - marks a tab no task owns, such as the assistant's own." >&2
	echo "slots, tab, and set-tab read and write <checkout>/.claude/agents/orca-tabs.yml, one tab id per agent." >&2
	echo "tab prints the tab id and handle of an open tab, and nothing for an empty slot or a closed tab, whose slot it empties." >&2
	echo "ready polls every 5 seconds, caps the timeout at 120, and prints the first task row" >&2
	echo "whose agent is not working, then a tab and done, waiting, or missing." >&2
	echo "It exits 0 on a row, 3 when every row is still working at the timeout, and 1 when no task row exists." >&2
	echo "Handles limit the check to those rows, so an idle tab of a task between steps is never reported." >&2
	exit 2
}

ACTION=${1:-}
case "$ACTION" in
add) [ $# -eq 8 ] || usage ;;
remove | holder) [ $# -eq 3 ] || usage ;;
ready) [ $# -ge 3 ] || usage ;;
list | prune) [ $# -eq 2 ] || usage ;;
slots) [ $# -eq 3 ] || usage ;;
tab) [ $# -eq 4 ] || usage ;;
set-tab) [ $# -eq 5 ] || usage ;;
*) usage ;;
esac
shift

TAB=$(printf '\t')
NL='
'

check_field() {
	case "$1" in
	'' | *"$TAB"* | *"$NL"*) echo "✗ not a valid value: $1" >&2; exit 2 ;;
	esac
}

check_name() {
	check_field "$1"
	[ "$1" = - ] && return 0
	case "$1" in
	*/* | *..* | .*) echo "✗ not a valid name: $1" >&2; exit 2 ;;
	esac
}

if [ "$ACTION" = add ]; then
	check_name "$2"
	check_name "$3"
	for value in "$4" "$5" "$6" "$7"; do
		check_field "$value"
	done
fi

if [ "$ACTION" = ready ]; then
	case "$2" in
	'' | *[!0-9]*) echo "✗ not a whole number of seconds: $2" >&2; exit 2 ;;
	esac
fi

tab_roles() {
	printf '%s\n' baozi-conductor baozi-librarian baozi-planner baozi-coder baozi-tester baozi-debugger baozi-reviewer baozi-shipper
}

case "$ACTION" in
slots | tab | set-tab)
	check_field "$2"
	[ -d "$2" ] || { echo "✗ no such checkout: $2" >&2; exit 1; }
	if [ "$ACTION" != slots ]; then
		check_name "$3"
		if ! tab_roles | grep -qx -- "$3"; then
			echo "✗ $3 never gets an Orca tab. The agents with a tab are: $(tab_roles | tr '\n' ' ')" >&2
			exit 2
		fi
	fi
	[ "$ACTION" != set-tab ] || check_field "$4"
	;;
esac

command -v jq >/dev/null 2>&1 || { echo "✗ orca-tabs.sh needs jq on PATH" >&2; exit 1; }

PROJECT=$1
[ -d "$PROJECT" ] || { echo "✗ no such directory: $PROJECT" >&2; exit 1; }
if ! COMMON=$(git -C "$PROJECT" rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
	echo "✗ not a git repository: $PROJECT" >&2
	exit 1
fi
COMMON=$(CDPATH= cd -- "$COMMON" && pwd -P)

if [ -z "${BAOZI_HOME:-}${BAOOS_HOME:-}" ] && [ -z "${HOME:-}" ]; then
	echo "✗ neither \$BAOZI_HOME nor \$HOME is set" >&2
	exit 1
fi
HOME_DIR=$(sh "$(dirname -- "$0")/growth-home.sh" --path) || exit 1
NAME=$(basename -- "$(dirname -- "$COMMON")")
SUM=$(printf '%s' "$COMMON" | cksum | cut -d' ' -f1)
FILE="$HOME_DIR/orca/$NAME-$SUM.json"

rows() {
	if [ -f "$FILE" ]; then cat "$FILE"; else echo '[]'; fi
}

save() {
	mkdir -p "$(dirname -- "$FILE")"
	tmp=$(mktemp "$FILE.XXXXXX")
	if ! printf '%s\n' "$1" > "$tmp" || ! mv "$tmp" "$FILE"; then
		rm -f "$tmp"
		echo "✗ cannot write $FILE" >&2
		exit 1
	fi
}

physical() {
	if [ -d "$1" ]; then (CDPATH= cd -- "$1" && pwd -P); else printf '%s\n' "$1"; fi
}

tabfile() { printf '%s/.claude/agents/orca-tabs.yml\n' "$(physical "$1")"; }

ensure_tabs() {
	f=$(tabfile "$1")
	if [ ! -f "$f" ]; then
		mkdir -p "$(dirname -- "$f")"
		tab_roles | sed 's/$/:/' > "$f"
		return 0
	fi
	for r in $(tab_roles); do
		grep -q "^$r:" "$f" || printf '%s:\n' "$r" >> "$f"
	done
}

slot_of() {
	sed -n "s/^$2:[[:space:]]*\([^[:space:]#]*\).*/\1/p" "$(tabfile "$1")" | head -n 1
}

set_slot() {
	f=$(tabfile "$1")
	tmp=$(mktemp "$f.XXXXXX")
	if ! awk -v r="$2" -v v="$3" 'index($0, r ":") == 1 { print (v == "" ? r ":" : r ": " v); next } { print }' "$f" > "$tmp" \
		|| ! mv "$tmp" "$f"; then
		rm -f "$tmp"
		echo "✗ cannot write $f" >&2
		exit 1
	fi
}

orca_state() {
	orca terminal list --json > "$work/terms.json" 2>/dev/null || return 1
	orca worktree ps --json > "$work/ps.json" 2>/dev/null || return 1
	jq -s -e 'all(.[]; .ok == true) and (.[0].result.truncated != true)' "$work/terms.json" "$work/ps.json" >/dev/null 2>&1
}

open_handle() {
	h=$(jq -r --arg i "$1" '[.result.terminals[] | select(.tabId == $i) | .handle][0] // empty' "$work/terms.json")
	if [ -n "$h" ]; then
		printf '%s\n' "$h"
		return 0
	fi
	n=$(jq --arg i "$1" '[.result.worktrees[].agents[]? | select(.paneKey | startswith($i + ":"))] | length' "$work/ps.json")
	[ "$n" -gt 0 ] || return 1
	h=$(rows | jq -r --arg i "$1" --slurpfile t "$work/terms.json" \
		'[.[] | select(.tabId == $i) | .handle | select(. as $h | $t[0].result.terminals | map(.handle) | index($h))][0] // empty')
	[ -n "$h" ] || return 2
	printf '%s\n' "$h"
}

case "$ACTION" in
add)
	[ -d "$4" ] || { echo "✗ no such checkout: $4" >&2; exit 1; }
	checkout=$(physical "$4")
	current=$(rows)
	if [ -n "$(printf '%s' "$current" | jq -r --arg h "$6" '.[] | select(.handle == $h) | .handle')" ]; then
		echo "✗ $6 is already recorded in $FILE" >&2
		exit 1
	fi
	at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
	save "$(printf '%s' "$current" | jq --arg t "$2" --arg r "$3" --arg c "$checkout" --arg b "$5" \
		--arg h "$6" --arg i "$7" --arg at "$at" \
		'. + [{task: $t, role: $r, checkout: $c, branch: $b, handle: $h, tabId: $i, created: $at}]')"
	;;
remove)
	[ -f "$FILE" ] || exit 0
	save "$(rows | jq --arg h "$2" 'map(select(.handle != $h))')"
	;;
list)
	rows | jq -r '.[] | [.task, .role, .checkout, .branch, .handle, .tabId, .created] | @tsv'
	;;
holder)
	checkout=$(physical "$2")
	rows | jq -r --arg c "$checkout" '[.[] | select(.checkout == $c and .task != "-") | .task] | unique | .[]'
	;;
ready)
	timeout=$2
	shift 2
	[ "$timeout" -le 120 ] || timeout=120
	only='[]'
	if [ $# -gt 0 ]; then
		only=$(printf '%s\n' "$@" | jq -R . | jq -sc .)
	fi
	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
	rows | jq --argjson only "$only" \
		'[.[] | select(.task != "-") | select(($only | length) == 0 or (.handle as $h | $only | index($h)))]' > "$work/watched.json"
	if [ "$(jq 'length' "$work/watched.json")" -eq 0 ]; then
		echo "✗ no task row to watch in $FILE" >&2
		exit 1
	fi
	deadline=$(($(date +%s) + timeout))
	while :; do
		if ! orca worktree ps --json > "$work/ps.json" 2>/dev/null \
			|| ! orca terminal list --json > "$work/terms.json" 2>/dev/null; then
			echo "✗ orca worktree ps or orca terminal list failed" >&2
			exit 1
		fi
		if ! jq -e '.ok == true' "$work/ps.json" "$work/terms.json" >/dev/null 2>&1; then
			echo "✗ orca worktree ps or orca terminal list did not return ok" >&2
			exit 1
		fi
		jq '[.result.worktrees[].agents[]? | {paneKey, state}]' "$work/ps.json" > "$work/agents.json"
		jq '[.result.terminals[] | {handle, tabId, leafId}]' "$work/terms.json" > "$work/leaves.json"
		first=$(jq -r --slurpfile agents "$work/agents.json" --slurpfile leaves "$work/leaves.json" '
			[.[]
				| . as $r
				| ($leaves[0] | map(select(.handle == $r.handle)) | .[0]) as $term
				| ($agents[0] | map(select(.paneKey | startswith($r.tabId + ":")))) as $intab
				| (if $term == null then "missing"
					elif $term.tabId == $r.tabId then
						($agents[0] | map(select(.paneKey == ($r.tabId + ":" + $term.leafId))) | .[0].state // "missing")
					elif ($intab | length) == 1 then $intab[0].state
					else "missing" end) as $state
				| select($state != "working")
				| [$r.task, $r.role, $r.checkout, $r.branch, $r.handle, $r.tabId, $r.created, $state]
				| @tsv][0] // empty' "$work/watched.json")
		if [ -n "$first" ]; then
			printf '%s\n' "$first"
			exit 0
		fi
		now=$(date +%s)
		[ "$now" -lt "$deadline" ] || exit 3
		wait_for=5
		[ $((deadline - now)) -ge "$wait_for" ] || wait_for=$((deadline - now))
		sleep "$wait_for"
	done
	;;
prune)
	if ! out=$(orca terminal list --json 2>/dev/null) \
		|| [ "$(printf '%s' "$out" | jq -r '.ok == true and .result.truncated != true' 2>/dev/null)" != true ]; then
		echo "✗ orca terminal list failed or was truncated; no row was pruned" >&2
		exit 1
	fi
	live=$(printf '%s' "$out" | jq -c '[.result.terminals[].handle]')
	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
	{ physical "$PROJECT"; rows | jq -r '.[].checkout'; } | sort -u > "$work/checkouts"
	if [ -f "$FILE" ]; then
		current=$(rows)
		printf '%s' "$current" | jq -r --argjson live "$live" \
			'.[] | select(.handle as $h | $live | index($h) | not) | ["pruned", .handle, .task, .role] | @tsv'
		save "$(printf '%s' "$current" | jq --argjson live "$live" 'map(select(.handle as $h | $live | index($h)))')"
	fi
	filled=0
	while IFS= read -r c; do
		[ -f "$(tabfile "$c")" ] || continue
		for r in $(tab_roles); do
			[ -z "$(slot_of "$c" "$r")" ] || filled=1
		done
	done < "$work/checkouts"
	[ "$filled" -eq 1 ] || exit 0
	if ! orca_state; then
		echo "✗ orca worktree ps failed; no tab slot was emptied" >&2
		exit 1
	fi
	while IFS= read -r c; do
		[ -f "$(tabfile "$c")" ] || continue
		for r in $(tab_roles); do
			id=$(slot_of "$c" "$r")
			[ -n "$id" ] || continue
			open_handle "$id" >/dev/null && rc=0 || rc=$?
			[ "$rc" -eq 1 ] || continue
			set_slot "$c" "$r" ""
			printf 'emptied\t%s\t%s\t%s\n' "$c" "$r" "$id"
		done
	done < "$work/checkouts"
	;;
slots)
	ensure_tabs "$2"
	for r in $(tab_roles); do
		printf '%s\t%s\n' "$r" "$(slot_of "$2" "$r")"
	done
	;;
tab)
	ensure_tabs "$2"
	id=$(slot_of "$2" "$3")
	[ -n "$id" ] || exit 0
	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
	if ! orca_state; then
		echo "✗ orca terminal list or orca worktree ps failed; the slot of $3 is kept" >&2
		exit 1
	fi
	h=$(open_handle "$id") && rc=0 || rc=$?
	case $rc in
	0) printf '%s\t%s\n' "$id" "$h" ;;
	2)
		echo "✗ the tab $id of $3 is open, but Orca names no terminal handle for it" >&2
		exit 1
		;;
	*)
		set_slot "$2" "$3" ""
		echo "→ the tab $id of $3 is closed, so its slot is empty now" >&2
		;;
	esac
	;;
set-tab)
	ensure_tabs "$2"
	cur=$(slot_of "$2" "$3")
	if [ -n "$cur" ] && [ "$cur" != "$4" ]; then
		work=$(mktemp -d)
		trap 'rm -rf "$work"' EXIT
		if ! orca_state; then
			echo "✗ orca terminal list or orca worktree ps failed; the slot of $3 is kept" >&2
			exit 1
		fi
		open_handle "$cur" >/dev/null && rc=0 || rc=$?
		if [ "$rc" -ne 1 ]; then
			echo "✗ $3 already has the open tab $cur in $2. Close that tab, or empty its slot, first" >&2
			exit 1
		fi
	fi
	set_slot "$2" "$3" "$4"
	;;
esac
