#!/bin/sh
set -eu

[ $# -eq 3 ] || { echo "usage: fleet-scope-check.sh <project-dir> <role> <task-name>" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
ROLE=$2
TASK=$3

writes=$(sh "$SCRIPTS/fleet-agent.sh" "$PROJECT" "$ROLE" writes)

if [ "$writes" = "plan-scope" ]; then
	exec sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$TASK"
fi

# --no-renames lists both sides of a rename, so moving a file out of a
# path outside the scope is caught as a deletion there.
if ! porcelain=$(cd "$PROJECT" && git status --porcelain --no-renames -uall); then
	echo "✗ cannot read git status in $PROJECT. Scope cannot be checked" >&2
	exit 2
fi
changed=$(printf '%s\n' "$porcelain" | cut -c4- | tr -d '"')

stray=""
for path in $changed; do
	found=0
	for glob in $writes; do
		case "$path" in
		$glob) found=1; break ;;
		esac
	done
	[ "$found" -eq 1 ] || stray="$stray$path
"
done

[ -z "$stray" ] && exit 0

echo "✗ Changes outside $ROLE's declared scope:"
printf '%s' "$stray" | while IFS= read -r p; do
	[ -n "$p" ] && printf '  ! %s\n' "$p"
done
echo
echo "Either widen the writes: line in .claude/agents/$ROLE.md and say why,"
echo "or revert them. Do not widen the scope silently."
exit 1
