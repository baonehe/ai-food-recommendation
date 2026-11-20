#!/bin/sh
set -eu

[ $# -eq 2 ] || {
	echo "usage: plane-config.sh <project-dir> <key>" >&2
	echo "Reads plane-<key> in <project-dir>/.claude/switches.yml, then <key> in the older .claude/plane.yml, then the template's switches.yml. An underscore in <key> is a hyphen in switches.yml." >&2
	echo "Exit 0 with the value, empty when the file leaves it empty, and 1 for a key no file has." >&2
	exit 2
}

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
NEW=plane-$(printf '%s' "$2" | tr '_' '-')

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

lookup "$PROJECT/.claude/switches.yml" "$NEW" \
	|| lookup "$PROJECT/.claude/plane.yml" "$2" \
	|| lookup "$CLAUDE_DIR/templates/switches.yml" "$NEW" \
	|| {
		echo "plane-config.sh: no setting named '$2' in .claude/switches.yml or the template" >&2
		exit 1
	}
