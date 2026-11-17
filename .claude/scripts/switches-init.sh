#!/bin/sh
# usage: switches-init.sh <project-dir>
#
# Creates <project-dir>/.claude/switches.yml from .claude/templates/switches.yml
# when the project has none, and never changes one that exists. A key the
# project's older flow.yml, quick.yml, plane.yml, backlog.yml, pages.yml, or
# parallel.yml sets
# keeps that value in the new file, under the prefixed name, so the project's
# behaviour does not change. Those older files stay where they are and are no
# longer read for a key the new file holds.
#
# Exit 0 on success, 2 on a bad argument.
set -eu

[ $# -eq 1 ] || { echo "usage: switches-init.sh <project-dir>" >&2; exit 2; }
[ -d "$1" ] || { echo "switches-init.sh: no such project folder: $1" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TARGET="$PROJECT/.claude/switches.yml"
TEMPLATE="$CLAUDE_DIR/templates/switches.yml"

if [ -f "$TARGET" ]; then
	echo "✓ .claude/switches.yml already exists, left as it is"
	exit 0
fi

mkdir -p "$PROJECT/.claude"
cp "$TEMPLATE" "$TARGET"

carry() {
	old="$PROJECT/.claude/$1"
	prefix=$2
	shift 2
	[ -f "$old" ] || return 0
	for key in "$@"; do
		new=$prefix$(printf '%s' "$key" | tr '_' '-')
		value=$(awk -v key="$key" '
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
		' "$old") || continue
		VALUE=$value awk -v key="$new" '
			index($0, key ":") == 1 { print (ENVIRON["VALUE"] == "" ? key ":" : key ": " ENVIRON["VALUE"]); next }
			{ print }
		' "$TARGET" > "$TARGET.tmp"
		mv "$TARGET.tmp" "$TARGET"
	done
}

carried=''
for entry in \
	"flow.yml||preset loop-on repair-role planner-decides clear-after critique-rounds dispatch" \
	"quick.yml||max-files sensitive-domains" \
	"plane.yml|plane-|project source state_backlog state_todo state_in_progress state_review state_done" \
	"backlog.yml|backlog-|kind location" \
	"pages.yml|pages-|dir" \
	"parallel.yml|parallel-|mode kind"; do
	file=${entry%%|*}
	rest=${entry#*|}
	prefix=${rest%%|*}
	keys=${rest#*|}
	if [ -f "$PROJECT/.claude/$file" ]; then
		carry "$file" "$prefix" $keys
		carried="$carried $file"
	fi
done

echo "+ .claude/switches.yml"
echo "  Every key is described in .claude/references/settings.md."
for file in $carried; do
	echo "  Carried over the values of .claude/$file. It is no longer read for a key the new file holds."
done
