#!/bin/sh
# usage: disabled-list.sh <hook|guard> [project-dir]
#
# Prints the names switched off for one kind, separated by commas, or nothing.
# A non-empty BAOZI_DISABLED_HOOKS or BAOZI_DISABLED_GUARDS (BAOOS_ before 5.0.0)
# is the whole answer. Otherwise the answer is the disabled-hooks or
# disabled-guards line of <project-dir>/.claude/switches.yml. Names split on
# commas and spaces, and a "#" after a space starts a comment. The project
# folder defaults to the current one.
#
# A hook asks with one line, and exits when its own name is in the list:
#   case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook . 2>/dev/null)," in *,<name>,*) exit 0 ;; esac
#
# Exit 0 always, 2 on a bad argument.
set -eu

case "${1:-}" in
hook)
	list=${BAOZI_DISABLED_HOOKS:-${BAOOS_DISABLED_HOOKS:-}}
	key=disabled-hooks
	;;
guard)
	list=${BAOZI_DISABLED_GUARDS:-${BAOOS_DISABLED_GUARDS:-}}
	key=disabled-guards
	;;
*)
	echo "usage: disabled-list.sh <hook|guard> [project-dir]" >&2
	exit 2
	;;
esac
[ $# -le 2 ] || { echo "usage: disabled-list.sh <hook|guard> [project-dir]" >&2; exit 2; }

if [ -z "$list" ]; then
	file=${2:-.}/.claude/switches.yml
	if [ -f "$file" ]; then
		list=$(awk -v key="$key" '
			index($0, key ":") == 1 {
				v = $0
				sub("^[^:]*:[ \t]*", "", v)
				sub(/^#.*$/, "", v)
				sub(/[ \t]+#.*$/, "", v)
				print v
				exit
			}
		' "$file")
	fi
fi

printf '%s\n' "$list" | tr -d '\133\135\042\047' | tr -s ' \t,' ',,,' | sed 's/^,//; s/,$//'
