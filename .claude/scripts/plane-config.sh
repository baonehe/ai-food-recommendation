#!/bin/sh
set -eu

[ $# -eq 2 ] || {
	echo "usage: plane-config.sh <project-dir> <key>" >&2
	echo "Exit 0 with the value, empty when the file leaves it empty, and 1 for a key neither file has." >&2
	exit 2
}

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)

lookup() {
	[ -f "$1" ] || return 1
	awk -v key="$2" '
		$0 ~ "^" key ":" {
			v = $0
			sub("^" key ":[ \t]*", "", v)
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

if ! lookup "$PROJECT/.claude/plane.yml" "$2" && ! lookup "$CLAUDE_DIR/templates/plane.yml" "$2"; then
	echo "plane-config.sh: no setting named '$2' in .claude/plane.yml or the template" >&2
	exit 1
fi
