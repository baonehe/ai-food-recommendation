#!/bin/sh
set -eu

WRITE=0
if [ "${1:-}" = "--write" ]; then
	WRITE=1
	shift
fi

[ $# -eq 1 ] || { echo "usage: plans-status.sh [--write] <plans.yml>" >&2; exit 2; }
[ -f "$1" ] || { echo "✗ no such file: $1" >&2; exit 1; }

YML=$1
DIR=$(CDPATH= cd -- "$(dirname -- "$YML")" && pwd)
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

entries=$(awk '
	function flush() {
		if (file == "") return
		printf "%s\t%s\t%s\t%s\t%s\n", file, title, created, deliverable, note
		file = ""; title = ""; created = ""; deliverable = ""; note = ""
	}
	/^[[:space:]]*#/ { next }
	/^[[:space:]]*-[[:space:]]+file:/ {
		flush()
		file = $0; sub(/^[[:space:]]*-[[:space:]]+file:[[:space:]]*/, "", file)
		next
	}
	/^[[:space:]]+title:/       { title = $0;       sub(/^[[:space:]]*title:[[:space:]]*/, "", title);             next }
	/^[[:space:]]+created:/     { created = $0;     sub(/^[[:space:]]*created:[[:space:]]*/, "", created);         next }
	/^[[:space:]]+deliverable:/ { deliverable = $0; sub(/^[[:space:]]*deliverable:[[:space:]]*/, "", deliverable); next }
	/^[[:space:]]+note:/        { note = $0;        sub(/^[[:space:]]*note:[[:space:]]*/, "", note);               next }
	END { flush() }
' "$YML")

[ -n "$entries" ] || { echo "✗ no plans listed in $YML" >&2; exit 1; }

# The loop runs in a subshell, so a marker file carries its failure out. An
# index naming a plan that does not exist is an error.
MISSING=$(mktemp)
trap 'rm -f "$MISSING"' EXIT INT TERM

printf '%s\n' "$entries" | while IFS="$(printf '\t')" read -r file title created deliverable note; do
	plan="$DIR/$file"
	if [ ! -f "$plan" ]; then
		printf '✗ listed in %s but not on disk: %s\n' "$YML" "$file" >&2
		printf '%s\n' "$file" >> "$MISSING"
		continue
	fi

	progress=$(sh "$SCRIPTS/plan-progress.sh" "$plan")
	total=$(printf '%s\n' "$progress" | grep -c . || true)
	done_n=$(printf '%s\n' "$progress" | grep -c 'done$' || true)

	if [ "$done_n" -eq 0 ]; then
		state=not-started
	elif [ "$done_n" -eq "$total" ]; then
		state=complete
		awk '
			/^[ \t]*```/ { fence = !fence; next }
			fence { next }
			/^## / { outcome = ($0 ~ /^## Outcome[ \t]*$/); caveats = 0; next }
			/^### / { caveats = outcome && ($0 ~ /^### Caveats[ \t]*$/); next }
			caveats && /^[ \t]*[-*] / { found = 1; exit }
			END { exit !found }
		' "$plan" && state=caveats
	else
		state=in-progress
	fi

	printf '%s\t%s/%s\t%s\t%s\n' "$state" "$done_n" "$total" "$file" "$title$(
		[ -n "$note" ] && printf '  ⚠ %s' "$note"
	)"

	[ "$WRITE" -eq 1 ] || continue

	# Only the Status: segment is rewritten. Created: and Updated: are facts about
	# the file, and this script does not derive them.
	label=$(printf '%s' "$state" | sed 's/^complete$/**Complete**/; s/^caveats$/**Complete with caveats**/; s/^not-started$/**Not started**/; s/^in-progress$/**In progress**/')
	stamp="Status: $label ($done_n/$total task)"
	[ -n "$note" ] && stamp="$stamp, $note"
	tmp="$plan.tmp.$$"
	awk -v new="$stamp" '
		!stamped && /^(Status|Created): / {
			stamped = 1
			tail = $0
			sub(/^Status: [^·]*·[[:space:]]*/, "", tail)
			sub(/^Created: /, "Created: ", tail)
			print new " · " tail
			next
		}
		{ print }
	' "$plan" > "$tmp" && mv "$tmp" "$plan"
done

[ -s "$MISSING" ] && exit 1
exit 0
