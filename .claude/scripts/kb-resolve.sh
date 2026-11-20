#!/bin/sh
set -eu

[ $# -ge 2 ] || { echo "usage: kb-resolve.sh <project-dir> <arg> [arg...]" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ENTRY="$CLAUDE_DIR/templates/repeating-entry"
TPL="$CLAUDE_DIR/templates/knowledge-base-skeleton"
PROJECT=$(CDPATH= cd -- "$1" && pwd)
KB="$PROJECT/knowledge-base"
shift

# make_entry calls mkdir -p, so before /baozi-setup-knowledgebase an entry form would build a
# lone folder no dashboard row knows about, and report success.
[ -d "$KB" ] || {
	echo "✗ no knowledge-base/ in $PROJECT" >&2
	echo "  run /baozi-setup-knowledgebase first. It creates the structure this fills" >&2
	exit 1
}

# Every name reaches a file path and a sed replacement, so a slash would write
# outside knowledge-base/ and an & or | would be read as sed syntax.
check_name() {
	case "$1" in
	''|.|..|*[!A-Za-z0-9._-]*)
		echo "✗ invalid name: $1" >&2
		echo "  letters, digits, dots, dashes and underscores only" >&2
		exit 2
		;;
	esac
}

make_page() {
	sh "$CLAUDE_DIR/scripts/scaffold.sh" "$PROJECT" "$@" >/dev/null
	printf '%s\n' "$@"
}

list_section() {
	[ -d "$TPL/$1" ] || { echo "✗ no such section: $1" >&2; exit 1; }
	pages=$(find "$TPL/$1" -maxdepth 1 -type f -name '*.md' \
		| sed "s|^$TPL/||" | sort)
	# Unquoted on purpose: one relative path per word, and none holds a space.
	make_page $pages
}

make_entry() {
	rel=$1; tpl=$2; name=$3
	dest="$KB/$rel"
	if [ ! -e "$dest" ]; then
		mkdir -p "$(dirname -- "$dest")"
		sed -e "s|{{NAME}}|$name|g" \
		    -e "s|{{DATE}}|$(date +%F)|g" \
		    "$ENTRY/$tpl" > "$dest"
	fi
	printf '%s\n' "$rel"
}

kind=$1
shift

case "$kind" in
scope)           make_page SCOPE.md ;;
architecture)    make_page ARCHITECTURE.md ;;
conventions)     make_page CONVENTIONS.md ;;
testing)         make_page TESTING.md ;;
workflow)        make_page WORKFLOW.md ;;
glossary)        make_page GLOSSARY.md ;;
declined)        make_page DECLINED.md ;;
operations)      list_section operations ;;
required)
	[ $# -eq 0 ] || { echo "usage: /baozi-knowledge required" >&2; exit 2; }
	pages=$(sh "$CLAUDE_DIR/scripts/kb-status.sh" "$PROJECT" \
		| awk -F'\t' '$1 == "required" && $2 != "filled" { print $3 }')
	# Unquoted on purpose, as in list_section.
	[ -z "$pages" ] || make_page $pages
	;;

module)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge module <name>" >&2; exit 2; }
	check_name "$1"
	make_entry "modules/$1.md" module.md "$1"
	;;
data-model)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge data-model <name>" >&2; exit 2; }
	check_name "$1"
	make_entry "data-model/$1.md" data-model.md "$1"
	;;
domain)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge domain <name>" >&2; exit 2; }
	check_name "$1"
	make_entry "domain/$1.md" domain.md "$1"
	;;
api)
	if [ $# -eq 1 ] && [ "$1" = "common" ]; then
		list_section api/common
	elif [ $# -eq 2 ]; then
		check_name "$1"
		check_name "$2"
		make_entry "api/$1/$2.md" api.md "$2"
	else
		echo "usage: /baozi-knowledge api common | /baozi-knowledge api <group> <name>" >&2
		exit 2
	fi
	;;
# Dated, so two branches each adding a decision never claim the same next
# number and collide on merge.
decision|adr)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge decision <slug>" >&2; exit 2; }
	check_name "$1"
	make_entry "decisions/$(date +%F)-$1.md" decision.md "$1"
	;;
troubleshooting)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge troubleshooting <name>" >&2; exit 2; }
	check_name "$1"
	make_entry "troubleshooting/$1.md" troubleshooting.md "$1"
	;;
feature)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge feature <name>" >&2; exit 2; }
	check_name "$1"
	make_entry "features/$1.md" feature.md "$1"
	;;
# The template is created off, so a half-written pattern never fires.
guard)
	[ $# -eq 1 ] || { echo "usage: /baozi-knowledge guard <name>" >&2; exit 2; }
	check_name "$1"
	make_entry "guards/$1.md" guard.md "$1"
	;;
*)
	echo "✗ unknown section: $kind" >&2
	echo "valid: required scope architecture conventions testing workflow glossary operations" >&2
	echo "       module data-model domain api decision troubleshooting feature guard" >&2
	exit 1
	;;
esac
