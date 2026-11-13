#!/bin/sh
set -eu

usage() {
	echo "usage: task-rename.sh <project-dir> <task-name> <new-slug>" >&2
	exit 2
}

[ $# -eq 3 ] || usage
TASK=$2
SLUG=$3
LC_ALL=C
export LC_ALL
case "$TASK" in
'' | */* | *..*) usage ;;
esac
case "$SLUG" in
'' | *[!a-z0-9-]* | -* | *- | *--*) usage ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASKS="$PROJECT/knowledge-base/tasks"
DIR="$TASKS/$TASK"
OLD_SLUG=$(printf '%s' "$TASK" | sed 's/^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-//')
[ -n "$OLD_SLUG" ] || usage
NEW="${TASK%"$OLD_SLUG"}$SLUG"
if [ ! -d "$DIR" ]; then
	echo "✗ no task folder: knowledge-base/tasks/$TASK" >&2
	exit 1
fi
if [ ! -f "$DIR/requirement.md" ] ||
	[ "$(sh "$CLAUDE_DIR/scripts/task-step.sh" --status "$PROJECT" "$TASK" requirement)" != Draft ]; then
	echo "✗ knowledge-base/tasks/$TASK/requirement.md must have a Draft Document Status" >&2
	exit 1
fi
if [ -e "$TASKS/$NEW" ] || [ -L "$TASKS/$NEW" ]; then
	echo "✗ task already exists: knowledge-base/tasks/$NEW" >&2
	exit 1
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
: > "$WORK/changed"

rewrite() {
	{ cat "$1"; printf '\001'; } | TR_OLD=$3 TR_NEW=$4 awk -v mode="$2" '
		BEGIN { old = ENVIRON["TR_OLD"]; new = ENVIRON["TR_NEW"] }
		function heading(line, out, start, p, before, after) {
			start = 1
			while ((p = index(substr(line, start), old)) > 0) {
				p += start - 1
				before = p > 1 ? substr(line, p - 1, 1) : ""
				after = substr(line, p + length(old), 1)
				out = out substr(line, start, p - start)
				if (before !~ /[[:alnum:]_]/ && after !~ /[[:alnum:]_]/) out = out new
				else out = out old
				start = p + length(old)
			}
			return out substr(line, start)
		}
		{
			line = $0
			last = sub(/\001$/, "", line)
			if (mode == "h1" && line ~ /^#[ \t]/) line = heading(line)
			if (mode == "blocked" && line ~ /^Blocked by:/) {
				n = split(substr(line, 12), entries, ",")
				line = "Blocked by:"
				for (i = 1; i <= n; i++) {
					entry = entries[i]
					trimmed = entry
					sub(/^[[:space:]]*/, "", trimmed)
					sub(/[[:space:]]*$/, "", trimmed)
					if (trimmed == old) {
						match(entry, /[^[:space:]]/)
						entry = substr(entry, 1, RSTART - 1) new substr(entry, RSTART + length(old))
					}
					line = line (i > 1 ? "," : "") entry
				}
			}
			printf "%s%s", line, last ? "" : "\n"
		}
	' > "$WORK/out"
	if ! cmp -s "$1" "$WORK/out"; then
		cat "$WORK/out" > "$1"
		if [ "$2" = blocked ]; then
			printf '%s\n' "${1#"$PROJECT/"}" >> "$WORK/changed"
		fi
	fi
}

mv "$DIR" "$TASKS/$NEW"
for file in "$TASKS/$NEW"/*.md; do
	[ -f "$file" ] || continue
	rewrite "$file" h1 "$OLD_SLUG" "$SLUG"
done
for file in "$TASKS"/*/requirement.md; do
	[ -f "$file" ] || continue
	[ "$file" != "$TASKS/$NEW/requirement.md" ] || continue
	rewrite "$file" blocked "$TASK" "$NEW"
done

sh "$CLAUDE_DIR/scripts/task-dashboard.sh" "$PROJECT" >/dev/null

printf '%s\n' "$NEW"
cat "$WORK/changed"
