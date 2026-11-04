#!/bin/sh
set -eu

usage() {
	echo "usage: orca-tabs.sh add <project-dir> <task> <role> <checkout> <branch> <handle> <tab-id>" >&2
	echo "       orca-tabs.sh remove <project-dir> <handle>" >&2
	echo "       orca-tabs.sh list <project-dir>" >&2
	echo "       orca-tabs.sh holder <project-dir> <checkout>" >&2
	echo "       orca-tabs.sh prune <project-dir>" >&2
	echo "A task of - marks a tab no task owns, such as the assistant's own." >&2
	exit 2
}

ACTION=${1:-}
case "$ACTION" in
add) [ $# -eq 8 ] || usage ;;
remove | holder) [ $# -eq 3 ] || usage ;;
list | prune) [ $# -eq 2 ] || usage ;;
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

command -v jq >/dev/null 2>&1 || { echo "✗ orca-tabs.sh needs jq on PATH" >&2; exit 1; }

PROJECT=$1
[ -d "$PROJECT" ] || { echo "✗ no such directory: $PROJECT" >&2; exit 1; }
if ! COMMON=$(git -C "$PROJECT" rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
	echo "✗ not a git repository: $PROJECT" >&2
	exit 1
fi
COMMON=$(CDPATH= cd -- "$COMMON" && pwd -P)

if [ -z "${BAOOS_HOME:-}" ] && [ -z "${HOME:-}" ]; then
	echo "✗ neither \$BAOOS_HOME nor \$HOME is set" >&2
	exit 1
fi
HOME_DIR=${BAOOS_HOME:-$HOME/.baoos}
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
prune)
	if ! out=$(orca terminal list --json 2>/dev/null) \
		|| [ "$(printf '%s' "$out" | jq -r '.ok == true and .result.truncated != true' 2>/dev/null)" != true ]; then
		echo "✗ orca terminal list failed or was truncated; no row was pruned" >&2
		exit 1
	fi
	live=$(printf '%s' "$out" | jq -c '[.result.terminals[].handle]')
	[ -f "$FILE" ] || exit 0
	current=$(rows)
	printf '%s' "$current" | jq -r --argjson live "$live" \
		'.[] | select(.handle as $h | $live | index($h) | not) | ["pruned", .handle, .task, .role] | @tsv'
	save "$(printf '%s' "$current" | jq --argjson live "$live" 'map(select(.handle as $h | $live | index($h)))')"
	;;
esac
