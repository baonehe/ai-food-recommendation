#!/bin/sh
# A key present in the project's file wins even when its value is empty.
set -eu

[ $# -eq 2 ] || { echo "usage: batch-config.sh <project-dir> <key>" >&2; exit 2; }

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

lookup "$PROJECT/.claude/batch.yml" "$2" || lookup "$CLAUDE_DIR/templates/batch.yml" "$2" || true
