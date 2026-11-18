#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: pages-config.sh <project-dir> <key>

Prints one HTML page setting. Reads pages-<key> in <project-dir>/.claude/switches.yml
first, then <key> in the older .claude/pages.yml, then the template's switches.yml,
key by key. A key the project sets empty stays empty.
Only flat "key: value" lines are read, and a "#" after a space starts a comment.

The dir key is the folder pages are written to. An empty value, an absolute
path, a path with "..", and a path under .claude/ are refused with exit 1.

Exit 0 on success, 1 for an unknown key or a refused value, 2 on a bad argument.
EOF
}

case "${1:-}" in
	--help)
		usage
		exit 0
		;;
esac

if [ $# -ne 2 ]; then
	usage >&2
	exit 2
fi

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if ! PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd); then
	echo "pages-config.sh: no such project folder: $1" >&2
	usage >&2
	exit 2
fi
KEY=$2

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

NEW=pages-$KEY
if value=$(lookup "$PROJECT/.claude/switches.yml" "$NEW"); then
	SOURCE=.claude/switches.yml
elif value=$(lookup "$PROJECT/.claude/pages.yml" "$KEY"); then
	SOURCE=.claude/pages.yml
elif value=$(lookup "$CLAUDE_DIR/templates/switches.yml" "$NEW"); then
	SOURCE=.claude/templates/switches.yml
else
	echo "pages-config.sh: no setting named '$KEY' in .claude/switches.yml or the template" >&2
	exit 1
fi

if [ "$KEY" = dir ]; then
	refuse=""
	case "$value" in
		'') refuse="is empty" ;;
		/*) refuse="is an absolute path" ;;
		*..*) refuse="holds .." ;;
		.claude | .claude/*) refuse="is inside .claude/, which every upgrade replaces" ;;
	esac
	if [ -n "$refuse" ]; then
		echo "pages-config.sh: dir '$value' $refuse in $SOURCE. Set a project-relative folder there, such as docs" >&2
		exit 1
	fi
fi

printf '%s\n' "$value"
