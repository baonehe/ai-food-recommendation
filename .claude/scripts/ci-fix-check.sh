#!/bin/sh
set -eu

[ $# -ge 1 ] && [ $# -le 2 ] || { echo "usage: ci-fix-check.sh <log-file> [<project-dir>]" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
LOG=$1
PROJECT=${2:-.}
SKILL="$CLAUDE_DIR/skills/bao-fix-ci/SKILL.md"

[ -f "$SKILL" ] || { echo "✗ cannot read the classes: $SKILL is missing" >&2; exit 2; }

if [ ! -f "$LOG" ]; then
	echo "✗ no CI fix log at $LOG"
	echo
	echo "  → record each fixed check as bao-fix-ci step 6 says"
	exit 1
fi

cells() {
	awk -v header="$2" '
		function trim(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
		/^[ \t]*\|/ {
			line = $0
			sub(/^[ \t]*\|/, "", line)
			sub(/\|[ \t]*$/, "", line)
			n = split(line, f, "|")
			if (!inside) { inside = (trim(f[1]) == header); next }
			if (line ~ /^[ \t:|-]+$/) next
			out = trim(f[1])
			for (i = 2; i <= n; i++) out = out "\t" trim(f[i])
			print out
			next
		}
		inside { exit }
	' "$1"
}

classes=$(cells "$SKILL" Kind | cut -f 1)
rows=$(cells "$LOG" Check)

problems=""
add() {
	problems="$problems  ✗ $1
"
}

TAB=$(printf '\t')
[ -n "$rows" ] || add "the log records no fixed check"

seen=""
while IFS="$TAB" read -r check class cause commit rest; do
	[ -n "$check$class$cause$commit" ] || continue
	if [ -z "$check" ] || [ -z "$class" ] || [ -z "$cause" ] || [ -z "$commit" ]; then
		add "a row has an empty field: | ${check:- } | ${class:- } | ${cause:- } | ${commit:- } |"
		continue
	fi
	printf '%s\n' "$classes" | grep -qxF -- "$class" \
		|| add "$check: class \"$class\" is not a Kind in the bao-fix-ci table"
	if ! git -C "$PROJECT" cat-file -e "$commit^{commit}" 2>/dev/null; then
		add "$check: commit $commit is not in this repository"
		continue
	fi
	# Compare full hashes, so a short and a long spelling of one commit match.
	full=$(git -C "$PROJECT" rev-parse "$commit^{commit}")
	other=$(printf '%s' "$seen" | awk -F "$TAB" -v c="$full" -v k="$class" -v w="$cause" '
		$1 == c && tolower($3) != tolower(w) { print $3; exit }
		$1 == c && $2 != k { print $2; exit }')
	[ -z "$other" ] \
		|| add "commit $commit fixes two causes, \"$other\" and \"$cause\": commit each cause on its own"
	seen="$seen$full$TAB$class$TAB$cause
"
done <<EOF
$rows
EOF

[ -z "$problems" ] && exit 0

echo "✗ the CI fix is not ready to push."
echo
echo "$LOG:"
printf '%s' "$problems"
echo
echo "Why this is blocked: one cause per commit is how a green check is traced"
echo "back to the fix that turned it."
exit 1
