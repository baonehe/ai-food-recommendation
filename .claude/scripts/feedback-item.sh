#!/bin/sh
set -eu

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/skills/bao-assistant/feedback-template.md"
CATALOG="$CLAUDE_DIR/skills/bao-case-audit/catalog.md"
CONF_TPL="$CLAUDE_DIR/templates/developer/feedback.yml"
NAME_MAX=120

usage() {
	echo "usage: feedback-item.sh <project-dir> [--project <name>] [--situation <text>] [--tried <text>] [--did <text>] [--friction <text>] [--severity blocker|annoying|idea] [--proposed <text>] [--case <id>|new case]" >&2
	exit 2
}

refuse() {
	echo "✗ Refused: $1" >&2
	echo "Nothing was filed." >&2
	exit 1
}

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
PROJECT_DIR=$(CDPATH= cd -P -- "$1" && pwd)
shift

NAME="" SITUATION="" TRIED="" DID="" FRICTION="" SEVERITY="" PROPOSED="" CASE=""
fields=0
while [ $# -gt 0 ]; do
	[ $# -ge 2 ] || usage
	case "$1" in
	--project)   NAME=$2 ;;
	--situation) SITUATION=$2; fields=1 ;;
	--tried)     TRIED=$2; fields=1 ;;
	--did)       DID=$2; fields=1 ;;
	--friction)  FRICTION=$2; fields=1 ;;
	--severity)  SEVERITY=$2; fields=1 ;;
	--proposed)  PROPOSED=$2; fields=1 ;;
	--case)      CASE=$2; fields=1 ;;
	*) usage ;;
	esac
	shift 2
done

flat() { printf '%s' "$1" | tr '\n\t\r' '   ' | sed 's/  */ /g; s/^ //; s/ $//'; }

if [ "$fields" -eq 0 ]; then
	[ ! -t 0 ] || usage
	input=$(cat)
	field() {
		printf '%s\n' "$input" | awk -v l="$1" '
			{ line = $0; sub(/^[ \t]*-?[ \t]*/, "", line) }
			tolower(substr(line, 1, length(l) + 1)) == tolower(l) ":" {
				print substr(line, length(l) + 2); exit
			}'
	}
	SITUATION=$(field Situation)
	TRIED=$(field Tried)
	DID=$(field "baoOS did")
	FRICTION=$(field Friction)
	SEVERITY=$(field Severity)
	PROPOSED=$(field "Proposed change")
	CASE=$(field "Catalog case")
	[ -n "$NAME" ] || NAME=$(field Project)
fi

SITUATION=$(flat "$SITUATION") TRIED=$(flat "$TRIED") DID=$(flat "$DID")
FRICTION=$(flat "$FRICTION") SEVERITY=$(flat "$SEVERITY")
PROPOSED=$(flat "$PROPOSED") CASE=$(flat "$CASE") NAME=$(flat "$NAME")

[ -n "$NAME" ] || NAME=$(basename -- "$PROJECT_DIR" | sed 's/[^A-Za-z0-9._-]/-/g; s/^\./-/')
case "$NAME" in
.*|*/*|*[!A-Za-z0-9._-]*) echo "✗ not a usable project name: $NAME" >&2; exit 2 ;;
esac

[ -n "$SITUATION" ] || refuse "the Situation is empty. Say what you were doing."
[ -n "$FRICTION" ] || refuse "the Friction is empty. Say what got in the way."
case "$SEVERITY" in
blocker)  PRIORITY=high ;;
annoying) PRIORITY=medium ;;
idea)     PRIORITY=low ;;
*) refuse "the Severity is '$SEVERITY'. Use blocker, annoying, or idea." ;;
esac
[ -n "$CASE" ] || CASE="new case"
case "$CASE" in
"new case"|[A-Z][0-9]|[A-Z][0-9][0-9]) ;;
*) refuse "the Catalog case is '$CASE'. Use an id such as E2, or 'new case'." ;;
esac
if [ "$CASE" != "new case" ] && [ -f "$CATALOG" ] &&
	! grep -Eq "^\| $CASE( |\*)" "$CATALOG"; then
	refuse "$CASE is not a case in $CATALOG. Use its id, or 'new case'."
fi
for v in TRIED DID PROPOSED; do
	eval "[ -n \"\$$v\" ] || $v='none given'"
done

HOME_DIR=${BAOOS_HOME:-${HOME:-}/.baoos}
canon() {
	_p=$1 _rest=""
	while [ ! -d "$_p" ]; do
		_rest="/$(basename -- "$_p")$_rest"
		_p=$(dirname -- "$_p")
	done
	printf '%s%s\n' "$(CDPATH= cd -P -- "$_p" && pwd)" "$_rest"
}
if [ -n "${BAOOS_HOME:-}${HOME:-}" ]; then
	target=$(canon "$HOME_DIR")
	case "$target/" in
	"$PROJECT_DIR/"*) refuse "\$BAOOS_HOME resolves inside the project: $target. Feedback settings belong outside every project." ;;
	"$CLAUDE_DIR/"*)  refuse "\$BAOOS_HOME resolves inside .claude/: $target. Every upgrade replaces it." ;;
	esac
fi

DEV_HOME=$(sh "$CLAUDE_DIR/scripts/growth-home.sh") || exit 1
CONF="$DEV_HOME/feedback.yml"
[ -f "$CONF" ] || cp "$CONF_TPL" "$CONF"

setting() {
	awk -v key="$1" '
		$0 ~ "^" key ":" {
			v = $0
			sub("^" key ":[ \t]*", "", v)
			sub(/^#.*$/, "", v)
			sub(/[ \t]+#.*$/, "", v)
			sub(/[ \t]+$/, "", v)
			print v
			exit
		}
	' "$CONF"
}
PLANE_PROJECT=$(setting project)
STATE=$(setting state)
[ -n "$STATE" ] || STATE=Todo
[ -n "$PLANE_PROJECT" ] ||
	refuse "no Plane project is set. Write its identifier after 'project:' in $CONF, such as project: AIPER."

ITEM_NAME=$(printf '%s' "$FRICTION" | awk -v max="$NAME_MAX" '{
	s = $0
	i = index(s, ". ")
	if (i > 0) s = substr(s, 1, i - 1)
	sub(/\.$/, "", s)
	if (length(s) > max) s = substr(s, 1, max) "..."
	print s
}')
SUM=$(printf '%s\n%s\n' "$SITUATION" "$FRICTION" | cksum | cut -d' ' -f1)

DATE=$(date +%F)
VERSION=$(cat "$CLAUDE_DIR/VERSION" 2>/dev/null || echo unknown)

export FB_DATE="$DATE" FB_PROJECT="$NAME" FB_VERSION="$VERSION" \
	FB_SITUATION="$SITUATION" FB_TRIED="$TRIED" FB_DID="$DID" \
	FB_FRICTION="$FRICTION" FB_SEVERITY="$SEVERITY" FB_PROPOSED="$PROPOSED" \
	FB_CASE="$CASE"

HTML=$(awk '
	$0 == "<!-- feedback-entry:end -->" { inside = 0 }
	inside && /^- / {
		out = ""; line = $0
		while (match(line, /\{\{[A-Z]+\}\}/)) {
			key = substr(line, RSTART + 2, RLENGTH - 4)
			out = out substr(line, 1, RSTART - 1) ENVIRON["FB_" key]
			line = substr(line, RSTART + RLENGTH)
		}
		line = substr(out line, 3)
		gsub(/&/, "\\&amp;", line)
		gsub(/</, "\\&lt;", line)
		gsub(/>/, "\\&gt;", line)
		i = index(line, ": ")
		items = items "<li><strong>" substr(line, 1, i) "</strong> " substr(line, i + 2) "</li>"
	}
	$0 == "<!-- feedback-entry:start -->" { inside = 1 }
	END { if (items != "") print "<ul>" items "</ul>" }
' "$TPL")
[ -n "$HTML" ] || { echo "✗ cannot read the entry shape: $TPL" >&2; exit 1; }

printf 'plane_project=%s\n' "$PLANE_PROJECT"
printf 'state=%s\n' "$STATE"
printf 'name=%s: %s\n' "$NAME" "$ITEM_NAME"
printf 'priority=%s\n' "$PRIORITY"
printf 'external_source=baoos-feedback\n'
printf 'external_id=%s/%s/%s\n' "$NAME" "$DATE" "$SUM"
printf 'description_html=%s\n' "$HTML"
