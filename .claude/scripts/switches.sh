#!/bin/sh
# usage: switches.sh <project-dir>
#
# Prints every Baozi switch as one row of four tab-separated fields:
#   name    hook:<name>, guard:<name>, flow.<key>, quick.<key>, autonomy.level,
#           parallel.mode, parallel.kind, or code-map.chars
#   value   on or off for a hook or a guard, the setting for the rest, "-" when
#           it is empty, "invalid" when its file holds a value Baozi refuses
#   source  default, file, or environment
#   note    the file or variable behind the value, or the reason for a refusal
#
# A hook or guard is off when it is named in BAOZI_DISABLED_HOOKS or
# BAOZI_DISABLED_GUARDS, or, when that variable is empty, in the disabled-hooks
# or disabled-guards line of .claude/switches.yml. Flow and quick keys read
# .claude/switches.yml, then the older flow.yml or quick.yml, then the template.
# Parallel keys read parallel-<key> there, then the older parallel.yml.
#
# Exit 0 on success, 2 on a bad argument.
set -eu

[ $# -eq 1 ] || { echo "usage: switches.sh <project-dir>" >&2; exit 2; }
[ -d "$1" ] || { echo "switches.sh: no such project folder: $1" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
SWITCHES="$PROJECT/.claude/switches.yml"

lookup() {
	[ -f "$1" ] || return 1
	awk -v key="$2" '
		index($0, key ":") == 1 {
			v = $0
			sub("^[^:]*:[ \t]*", "", v)
			sub(/^#.*$/, "", v)
			sub(/[ \t]+#.*$/, "", v)
			sub(/[ \t]+$/, "", v)
			print v
			found = 1
			exit
		}
		END { exit !found }
	' "$1"
}

row() {
	v=$2
	[ -n "$v" ] || v=-
	printf '%s\t%s\t%s\t%s\n' "$1" "$v" "$3" "$4"
}

listed() {
	case ",$1," in *,"$2",*) return 0 ;; esac
	return 1
}

list_rows() {
	kind=$1 var_note=$2 key=$3 known=$4 env=$5
	effective=$(sh "$CLAUDE_DIR/scripts/disabled-list.sh" "$kind" "$PROJECT")
	for name in $known; do
		if [ -n "$env" ]; then
			src=environment note=$var_note
		elif listed "$effective" "$name"; then
			src=file note=.claude/switches.yml
		else
			src=default note=
		fi
		if listed "$effective" "$name"; then state=off; else state=on; fi
		if [ "$kind:$name" = hook:claude-write-guard ] \
			&& ! grep -qs claude-write-guard "$PROJECT/.claude/settings.json" "$PROJECT/.claude/settings.local.json"; then
			note="${note:+$note; }not wired in settings, so it never runs"
		fi
		row "$kind:$name" "$state" "$src" "$note"
	done
	printf '%s\n' "$effective" | tr ',' '\n' | while IFS= read -r name; do
		[ -n "$name" ] || continue
		case " $known " in *" $name "*) continue ;; esac
		if [ -n "$env" ]; then src=environment note="$var_note; unknown $kind name"
		else src=file note=".claude/switches.yml; unknown $kind name"
		fi
		row "$kind:$name" off "$src" "$note"
	done
}

HOOKS="workflow-status code-map kb-freshness task-dashboard guard scope-guard stop-gate format skill-usage claude-write-guard"
list_rows hook BAOZI_DISABLED_HOOKS disabled-hooks "$HOOKS" "${BAOZI_DISABLED_HOOKS:-${BAOOS_DISABLED_HOOKS:-}}"

GUARDS=''
for f in "$CLAUDE_DIR"/guards/*.md; do
	[ -f "$f" ] || continue
	n=${f##*/}
	GUARDS="$GUARDS ${n%.md}"
done
list_rows guard BAOZI_DISABLED_GUARDS disabled-guards "$GUARDS" "${BAOZI_DISABLED_GUARDS:-${BAOOS_DISABLED_GUARDS:-}}"

config_rows() {
	tool=$1 old=$2
	shift 2
	for key in "$@"; do
		if lookup "$SWITCHES" "$key" >/dev/null; then
			src=file note=.claude/switches.yml
		elif lookup "$PROJECT/.claude/$old" "$key" >/dev/null; then
			src=file note=.claude/$old
		else
			src=default note=
		fi
		if value=$(sh "$CLAUDE_DIR/scripts/$tool-config.sh" "$PROJECT" "$key" 2>"$WORK_ERR"); then
			row "$tool.$key" "$value" "$src" "$note"
		else
			row "$tool.$key" invalid "$src" "$(head -n 1 "$WORK_ERR" | sed 's/^[a-z-]*\.sh: //')"
		fi
	done
}

WORK_ERR=$(mktemp)
trap 'rm -f "$WORK_ERR"' EXIT
config_rows flow flow.yml preset loop-on repair-role planner-decides clear-after critique-rounds dispatch
config_rows quick quick.yml max-files sensitive-domains

TAB=$(printf '\t')
level=$(sh "$CLAUDE_DIR/scripts/autonomy-level.sh" "$PROJECT" 2>/dev/null || printf 'guided\tthe level cannot be read\n')
if [ -f "$PROJECT/.claude/autonomy.yml" ]; then src=file; else src=default; fi
row autonomy.level "${level%%"$TAB"*}" "$src" "${level#*"$TAB"}"

parallel_row() {
	if value=$(lookup "$SWITCHES" "parallel-$1"); then
		src=file note=.claude/switches.yml
	elif value=$(lookup "$PROJECT/.claude/parallel.yml" "$1"); then
		src=file note=.claude/parallel.yml
	else
		value=$(lookup "$CLAUDE_DIR/templates/switches.yml" "parallel-$1" || true)
		src=default note=
	fi
	row "parallel.$1" "$value" "$src" "$note"
}
parallel_row mode
parallel_row kind

chars=${BAOZI_CODE_MAP_CHARS:-${BAOOS_CODE_MAP_CHARS:-}}
if [ -n "$chars" ]; then row code-map.chars "$chars" environment BAOZI_CODE_MAP_CHARS
else row code-map.chars 2000 default 'environment only'
fi
