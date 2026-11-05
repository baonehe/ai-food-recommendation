#!/bin/sh
set -u

[ $# -eq 2 ] || { echo "usage: final-check.sh <project-dir> <task-name>" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || { echo "✗ cannot enter $1" >&2; exit 2; }
TASK=$2
cd "$PROJECT" || exit 2

report=''
add() { report="$report$1
"; }

if ! out=$(sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$TASK" 2>/dev/null); then
	add "scope"
	add "$(printf '%s\n' "$out" | sed 's/^/  /')"
fi

lint=''
COMMANDS="knowledge-base/operations/commands.md"
if [ -f "$COMMANDS" ]; then
	lint=$(awk '
		/^## / { inside = ($0 ~ /lint/); next }
		inside && /^[[:space:]]*check:/ {
			sub(/^[[:space:]]*check:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); print; exit
		}
	' "$COMMANDS")
fi
boundary=''
[ ! -f knowledge-base/CONVENTIONS.md ] ||
	boundary=$(sed -n 's/^Module boundary check:[[:space:]]*//p' knowledge-base/CONVENTIONS.md | head -n 1)
limit=''
command -v timeout >/dev/null 2>&1 && limit='timeout 100'
for kind in lint boundary; do
	if [ "$kind" = lint ]; then command=$lint; else command=$boundary; fi
	case "$command" in '' | none | None | *____*) continue ;; esac
	if out=$($limit sh -c "$command" 2>&1); then continue; fi
	add "$kind: \$ $command"
	add "$(printf '%s\n' "$out" | head -n 20 | sed 's/^/  /')"
done

start=''
PROGRESS="knowledge-base/tasks/$TASK/progress.md"
if [ -f "$PROGRESS" ]; then
	start=$(sed -n 's/.*Started at `\([0-9a-f]\{7,40\}\)`.*/\1/p' "$PROGRESS" | head -n 1)
	if [ -n "$start" ]; then
		start=$(git rev-parse --verify --quiet "$start^{commit}" 2>/dev/null) || start=''
	fi
	if [ -n "$start" ] && ! git merge-base --is-ancestor "$start" HEAD 2>/dev/null; then
		start=''
	fi
fi
if [ -n "$start" ]; then
	base=$start
else
	base=$(sh "$SCRIPTS/base-ref.sh" "$PROJECT" "$TASK" 2>/dev/null | cut -f1) || base=''
	[ -n "$base" ] || base=HEAD
fi
markdown=$(sh "$SCRIPTS/diff-scope.sh" "$PROJECT" "$TASK" 2>/dev/null | grep '\.md$') || markdown=''
if [ -n "$start" ]; then
	since=$( {
		git -c core.quotePath=false diff --name-only "$start"
		git -c core.quotePath=false ls-files --others --exclude-standard
	} | sort -u)
	markdown=$(printf '%s\n' "$markdown" | while IFS= read -r path; do
		[ -n "$path" ] || continue
		printf '%s\n' "$since" | grep -Fxq -- "$path" && printf '%s\n' "$path"
	done)
fi
hits=$(printf '%s\n' "$markdown" | while IFS= read -r path; do
	[ -f "$path" ] || continue
	found=$( {
		sh "$SCRIPTS/writing-check.sh" "$path" 2>/dev/null
		sh "$SCRIPTS/markdownlint-check.sh" "$path" 2>/dev/null
	} | sed '/^$/d')
	[ -n "$found" ] || continue
	if git ls-files --error-unmatch -- "$path" >/dev/null 2>&1; then
		ADDED=$(git diff --no-color --no-ext-diff -U0 "$base" -- "$path" | awk '
			/^@@ / {
				match($0, /\+[0-9]+(,[0-9]+)?/)
				split(substr($0, RSTART + 1, RLENGTH - 1), r, ",")
				count = (r[2] == "") ? 1 : r[2]
				for (i = 0; i < count; i++) print r[1] + i
			}
		')
		export ADDED
		found=$(printf '%s\n' "$found" | awk -v f="$path" '
			BEGIN { n = split(ENVIRON["ADDED"], a, "\n"); for (i = 1; i <= n; i++) added[a[i]] = 1 }
			{
				rest = substr($0, length(f) + 2)
				split(rest, p, ":")
				if (p[1] in added) print
			}
		')
	fi
	[ -z "$found" ] || printf '%s\n' "$found"
done)
if [ -n "$hits" ]; then
	add "writing"
	add "$(printf '%s\n' "$hits" | sed 's/^/  /')"
fi

today=$(date +%F)
stale=$(printf '%s\n' "$markdown" | while IFS= read -r path; do
	[ -f "$path" ] || continue
	day=$(head -n 12 "$path" |
		sed -n 's/.*Updated:\{0,1\} *`\{0,1\}\([0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}\).*/\1/p' | head -n 1)
	if [ -n "$day" ] && [ "$day" != "$today" ]; then
		printf '%s: Updated is %s, set it to %s\n' "$path" "$day" "$today"
	fi
done)
if [ -n "$stale" ]; then
	add "dates"
	add "$(printf '%s\n' "$stale" | sed 's/^/  /')"
fi

if [ -z "$report" ]; then
	echo "✓ final-check: scope, lint, boundary, writing, and dates are clean for $TASK"
	exit 0
fi

echo "✗ final-check found problems in $TASK:"
echo
printf '%s' "$report"
echo
echo "Fix every line above, then run final-check.sh once more."
exit 1
