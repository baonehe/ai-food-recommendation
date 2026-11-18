#!/bin/sh
set -eu
set -f

usage() {
	echo "usage: fleet-scope-check.sh <project-dir> <role> <task-name>" >&2
	echo "       fleet-scope-check.sh snapshot <project-dir> <task-name>" >&2
	echo "       fleet-scope-check.sh changed <project-dir> <task-name>" >&2
	echo "  changed prints every path that changed since the snapshot, and exits 1 with no snapshot" >&2
	echo "  A writes glob may hold {pages}, which becomes the dir pages-config.sh prints" >&2
	exit 2
}

[ $# -eq 3 ] || usage

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [ "$1" = snapshot ] || [ "$1" = changed ]; then
	MODE=$1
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
NEW_SNAP="$GITDIR/baozi/scope-snapshot-$TASK" OLD_SNAP="$GITDIR/baoos/scope-snapshot-$TASK"
SNAP=$NEW_SNAP
[ -f "$NEW_SNAP" ] || SNAP=$OLD_SNAP

TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT HUP INT TERM

if [ "$MODE" = snapshot ]; then
	state_of "$PROJECT" > "$TMPD/now"
	mkdir -p "$GITDIR/baozi"
	cp "$TMPD/now" "$NEW_SNAP.tmp"
	mv "$NEW_SNAP.tmp" "$NEW_SNAP"
	echo "✓ scope snapshot recorded for $TASK ($(wc -l < "$TMPD/now" | tr -d ' ') paths)"
	exit 0
fi

changed_since() {
	awk -F'\t' '
		FILENAME == ARGV[1] { before[$1] = $2; next }
		{ seen[$1] = 1; if (!($1 in before) || before[$1] != $2) print $1 }
		END { for (p in before) if (!(p in seen)) print p }
	' "$SNAP" "$TMPD/now" | sort -u
}

if [ "$MODE" = changed ]; then
	[ -f "$SNAP" ] || { echo "✗ no scope snapshot for $TASK in $PROJECT" >&2; exit 1; }
	state_of "$PROJECT" > "$TMPD/now"
	changed_since
	exit 0
fi

writes=$(sh "$SCRIPTS/fleet-agent.sh" "$PROJECT" "$ROLE" writes)
case "$writes" in
*'{pages}'*)
	if ! pages=$(sh "$SCRIPTS/pages-config.sh" "$PROJECT" dir); then
		echo "✗ cannot read the pages dir for $ROLE's writes: line" >&2
		exit 2
	fi
	pages=$(printf '%s' "$pages" | sed 's/[&|\\]/\\&/g')
	writes=$(printf '%s\n' "$writes" | sed "s|{pages}|$pages|g")
	;;
esac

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
	changed_since > "$TMPD/changed"
	grep -v -x -F -e 'knowledge-base/README.md' -e 'knowledge-base/tasks/README.md' \
		-e "knowledge-base/tasks/$TASK/flow.md" -e "knowledge-base/tasks/$TASK/steps.yml" "$TMPD/changed" > "$TMPD/judged" || true
	mv "$TMPD/judged" "$TMPD/changed"

	if [ "$writes" = "plan-scope" ]; then
		rc=0
		sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$TASK" --only-paths "$TMPD/changed" || rc=$?
		exit "$rc"
	fi
fi

sh "$SCRIPTS/session-paths.sh" outside "$PROJECT" "$TASK" < "$TMPD/changed" > "$TMPD/outside" 2>/dev/null || : > "$TMPD/outside"

stray=""
while IFS= read -r path; do
	[ -n "$path" ] || continue
	if grep -Fxq -- "$path" "$TMPD/outside"; then
		printf '⚠ Written outside this task, so not checked: %s\n' "$path" >&2
		continue
	fi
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
