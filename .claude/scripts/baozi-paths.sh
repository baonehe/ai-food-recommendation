#!/bin/sh
# Usage: baozi-paths.sh [--owned] <project-dir>
# Reads paths relative to the project root on stdin and prints the ones a task
# can have changed. With --owned it prints the Baozi-owned ones instead.
#
# install.sh and upgrade.sh write Baozi's own files under .claude/, and no task
# does, so a change to one of them is never a task's change. A path is
# Baozi-owned when it is .claude/.baozi-files, .baozi-sums, or .baozi-commit, when
# .claude/.baozi-files lists it, or when it no longer exists and an entry of
# .claude/MANIFEST names it or a directory above it, which means an upgrade
# deleted it. A project's own file under .claude/ is none of these. Before
# 5.0.0 the records were .claude/.baoos-files and .claude/.baoos-sums, which
# are read while the .baozi- ones are missing.
#
# A project with no .claude/.baozi-files, such as the Baozi source repo, has no
# Baozi-owned path.
set -eu

MODE=keep
if [ "${1:-}" = --owned ]; then
	MODE=owned
	shift
fi
[ $# -eq 1 ] || { echo "usage: baozi-paths.sh [--owned] <project-dir>" >&2; exit 2; }

PROJECT=$(CDPATH= cd -- "$1" && pwd)
REC=.baozi
[ -f "$PROJECT/.claude/.baozi-files" ] || [ ! -f "$PROJECT/.claude/.baoos-files" ] || REC=.baoos
RECORD="$PROJECT/.claude/$REC-files"
MANIFEST="$PROJECT/.claude/MANIFEST"

if [ ! -f "$RECORD" ]; then
	if [ "$MODE" = keep ]; then
		cat
	fi
	exit 0
fi

entries=''
if [ -f "$MANIFEST" ]; then
	entries=$(sed -e 's/[[:space:]]*$//' -e '/^#/d' -e '/^$/d' "$MANIFEST")
fi

owned() {
	rel=${1#.claude/}
	[ "$rel" != "$1" ] || return 1
	case "$rel" in
	.baozi-files|.baozi-sums|.baozi-commit|.baoos-files|.baoos-sums) return 0 ;;
	esac
	if grep -Fxq -- "$rel" "$RECORD"; then
		return 0
	fi
	if [ -e "$PROJECT/$1" ] || [ -L "$PROJECT/$1" ]; then
		return 1
	fi
	while IFS= read -r entry; do
		[ -n "$entry" ] || continue
		case "$rel" in
		"$entry"|"$entry"/*) return 0 ;;
		esac
	done <<EOF
$entries
EOF
	return 1
}

while IFS= read -r path; do
	[ -n "$path" ] || continue
	if owned "$path"; then
		if [ "$MODE" = owned ]; then
			printf '%s\n' "$path"
		fi
	elif [ "$MODE" = keep ]; then
		printf '%s\n' "$path"
	fi
done

exit 0
