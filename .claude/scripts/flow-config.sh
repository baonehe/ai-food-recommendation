#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: flow-config.sh <project-dir> <key>
       flow-config.sh <project-dir> dispatch <task-name>

Prints one flow setting. Reads <project-dir>/.claude/switches.yml first, then
.claude/flow.yml, then .claude/templates/switches.yml, key by key. Only flat "key: value" lines are read,
and a "#" after a space starts a comment. With a task name, dispatch reads the
"Dispatch:" line of knowledge-base/tasks/<task-name>/flow.md before both.

Keys: preset, loop-on, repair-role, planner-decides, clear-after, critique-rounds,
dispatch.

Exit 0 on success, 1 for an unknown key or a refused value, 2 on a bad argument.
EOF
}

case "${1:-}" in
	--help)
		usage
		exit 0
		;;
esac

if [ $# -eq 3 ] && [ "$2" = dispatch ]; then
	TASK=$3
	case "$TASK" in
	'' | */* | *..* | .*) echo "flow-config.sh: not a valid task name: $TASK" >&2; exit 2 ;;
	esac
elif [ $# -ne 2 ]; then
	usage >&2
	exit 2
else
	TASK=''
fi

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if ! PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd); then
	echo "flow-config.sh: no such project folder: $1" >&2
	usage >&2
	exit 2
fi
KEY=$2

case "$KEY" in
preset | loop-on | repair-role | planner-decides | clear-after | critique-rounds | dispatch) ;;
*) echo "flow-config.sh: unknown setting: $KEY" >&2; exit 1 ;;
esac

lookup() {
	[ -f "$1" ] || return 1
	awk -v key="$KEY" '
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

FLOW="$PROJECT/knowledge-base/tasks/$TASK/flow.md"
if [ -n "$TASK" ] && [ -f "$FLOW" ] && value=$(awk '
	/^Dispatch:/ {
		v = $0
		sub(/^Dispatch:[ \t]*/, "", v)
		sub(/[ \t]+$/, "", v)
		print v
		found = 1
		exit
	}
	END { exit !found }
' "$FLOW"); then
	SOURCE="knowledge-base/tasks/$TASK/flow.md"
elif value=$(lookup "$PROJECT/.claude/switches.yml"); then
	SOURCE=.claude/switches.yml
elif value=$(lookup "$PROJECT/.claude/flow.yml"); then
	SOURCE=.claude/flow.yml
elif value=$(lookup "$CLAUDE_DIR/templates/switches.yml"); then
	SOURCE=.claude/templates/switches.yml
else
	echo "flow-config.sh: no setting named '$KEY' in .claude/switches.yml or the template" >&2
	exit 1
fi

refuse() {
	echo "flow-config.sh: $1 in $SOURCE: $value" >&2
	exit 1
}

case "$KEY" in
preset)
	case "$value" in
	'') ;;
	*/* | .*) refuse "preset must name a file in .claude/templates/flows/" ;;
	*) [ -f "$CLAUDE_DIR/templates/flows/$value.md" ] || refuse "preset must name a file in .claude/templates/flows/" ;;
	esac
	;;
loop-on)
	case "$value" in red | yellow) ;; *) refuse "loop-on must be red or yellow" ;; esac
	;;
repair-role)
	case "$value" in baozi-coder | baozi-planner) ;; *) refuse "repair-role must be baozi-coder or baozi-planner" ;; esac
	;;
planner-decides)
	case "$value" in yes | no) ;; *) refuse "planner-decides must be yes or no" ;; esac
	;;
clear-after)
	set -f
	for role in $value; do
		case " baozi-librarian baozi-planner baozi-coder baozi-tester baozi-debugger baozi-reviewer baozi-shipper " in
		*" $role "*) ;;
		*) echo "flow-config.sh: unknown role in clear-after in $SOURCE: $role" >&2; exit 1 ;;
		esac
	done
	set +f
	;;
critique-rounds)
	case "$value" in
	'' | *[!0-9]* | 0 | 0*) refuse "critique-rounds must be a whole number of at least 1" ;;
	esac
	;;
dispatch)
	case "$value" in tabs | subagent) ;; *) refuse "dispatch must be tabs or subagent" ;; esac
	;;
esac

printf '%s\n' "$value"
