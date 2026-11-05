#!/bin/sh
set -eu
set -f

usage() {
	echo "usage: fleet-scope-check.sh <project-dir> <role> <task-name>" >&2
	echo "       fleet-scope-check.sh snapshot <project-dir> <task-name>" >&2
	exit 2
}

[ $# -eq 3 ] || usage

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [ "$1" = snapshot ]; then
	MODE=snapshot
	DIR=$2
	ROLE=''
	TASK=$3
else
	MODE=check
	DIR=$1
	ROLE=$2
	TASK=$3
fi

case "$TASK" in
'' | */* | *..*) echo "✗ task name must not contain '/' or '..': $TASK" >&2; exit 2 ;;
esac

PROJECT=$(CDPATH= cd -- "$DIR" && pwd)

state_of() {
	# --no-renames lists both sides of a rename, so moving a file out of a
	# path outside the scope is caught as a deletion there.
	if ! porcelain=$(cd "$1" && git -c core.quotePath=false status --porcelain --no-renames -uall); then
		echo "✗ cannot read git status in $1. Scope cannot be checked" >&2
		exit 2
	fi
	printf '%s\n' "$porcelain" | cut -c4- | sed 's/^"\(.*\)"$/\1/' | grep -v '^$' | sort -u |
		while IFS= read -r path; do
			if [ -d "$1/$path" ] && [ ! -L "$1/$path" ]; then
				sum=DIRECTORY
			elif [ -e "$1/$path" ] || [ -L "$1/$path" ]; then
				sum=$(git -C "$1" hash-object -- "$path" 2>/dev/null) || sum=UNHASHED
			else
				sum=DELETED
			fi
			printf '%s\t%s\n' "$path" "$sum"
		done
}

if ! GITDIR=$(git -C "$PROJECT" rev-parse --absolute-git-dir 2>/dev/null); then
	echo "✗ cannot read git status in $PROJECT. Scope cannot be checked" >&2
	exit 2
fi
SNAP="$GITDIR/baoos/scope-snapshot-$TASK"

TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT HUP INT TERM

if [ "$MODE" = snapshot ]; then
	state_of "$PROJECT" > "$TMPD/now"
	mkdir -p "$GITDIR/baoos"
	cp "$TMPD/now" "$SNAP.tmp"
	mv "$SNAP.tmp" "$SNAP"
	echo "✓ scope snapshot recorded for $TASK ($(wc -l < "$TMPD/now" | tr -d ' ') paths)"
	exit 0
fi

writes=$(sh "$SCRIPTS/fleet-agent.sh" "$PROJECT" "$ROLE" writes)

if [ ! -f "$SNAP" ]; then
	echo "⚠ no scope snapshot for $TASK in $PROJECT, so every changed path is checked. Run 'sh .claude/scripts/fleet-scope-check.sh snapshot $PROJECT $TASK' before the step" >&2
	if [ "$writes" = "plan-scope" ]; then
		rc=0
		sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$TASK" || rc=$?
		exit "$rc"
	fi
	state_of "$PROJECT" > "$TMPD/now"
	cut -f1 "$TMPD/now" > "$TMPD/changed"
else
	state_of "$PROJECT" > "$TMPD/now"
	awk -F'\t' '
		FILENAME == ARGV[1] { before[$1] = $2; next }
		{ seen[$1] = 1; if (!($1 in before) || before[$1] != $2) print $1 }
		END { for (p in before) if (!(p in seen)) print p }
	' "$SNAP" "$TMPD/now" | sort -u > "$TMPD/changed"
	grep -v -x -e 'knowledge-base/README.md' -e 'knowledge-base/tasks/README.md' "$TMPD/changed" > "$TMPD/judged" || true
	mv "$TMPD/judged" "$TMPD/changed"

	if [ "$writes" = "plan-scope" ]; then
		rc=0
		sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$TASK" --only-paths "$TMPD/changed" || rc=$?
		exit "$rc"
	fi
fi

stray=""
while IFS= read -r path; do
	[ -n "$path" ] || continue
	found=0
	for glob in $writes; do
		case "$path" in
		$glob) found=1; break ;;
		esac
	done
	[ "$found" -eq 1 ] || stray="$stray$path
"
done < "$TMPD/changed"

[ -z "$stray" ] && exit 0

echo "✗ Changes outside $ROLE's declared scope:"
printf '%s' "$stray" | while IFS= read -r p; do
	[ -n "$p" ] && printf '  ! %s\n' "$p"
done
echo
echo "Either widen the writes: line in .claude/agents/$ROLE.md and say why,"
echo "or revert them. Do not widen the scope silently."
exit 1
