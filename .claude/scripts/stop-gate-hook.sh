#!/bin/sh
set -u

# Read before any exit: Claude Code reports an unread stdin as a hook error.
INPUT=$(cat)

case ",${BAOOS_DISABLED_HOOKS:-}," in *,stop-gate,*) exit 0 ;; esac

# The main session is not held to these checks, because a developer may be
# doing unrelated work while a task sits half-built.
[ "${1:-}" = --subagent ] || exit 0
shift

note() { echo "stop-gate-hook: $1" >&2; }

[ $# -eq 1 ] || { note "no project directory given"; exit 0; }
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || { note "cannot enter $1"; exit 0; }
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

field() { printf '%s' "$INPUT" | sed -n "s/.*\"$1\" *: *\"\([^\"]*\)\".*/\1/p" | head -n 1; }

case "$INPUT" in
# A second stop in the same chain is never blocked, so one turn is blocked at most once.
*'"stop_hook_active":true'*|*'"stop_hook_active": true'*) exit 0 ;;
esac

# A check's colour codes and other control characters are dropped, because
# JSON forbids them raw.
ESC=$(printf '\033')
block() {
	reason=$(printf '%s' "$1" | sed "s/$ESC\\[[0-9;]*[A-Za-z]//g" | tr -d '\000-\010\013-\037' |
		sed 's/\\/\\\\/g; s/"/\\"/g; s/	/\\t/g' | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }')
	printf '{"decision":"block","reason":"%s"}\n' "$reason"
	exit 0
}

transcript=$(field agent_transcript_path)
[ -f "$transcript" ] || { note "no agent transcript to find the task in"; exit 0; }
problems=''
for dir in "$PROJECT"/knowledge-base/tasks/*/; do
	task=$(basename -- "$dir")
	[ -f "$dir/progress.md" ] || continue
	[ -f "$dir/summary.md" ] && continue
	grep -qF -- "$task" "$transcript" || continue
	if ! stray=$(sh "$SCRIPTS/scope-check.sh" "$PROJECT" "$task" 2>/dev/null); then
		problems="$problems$stray
"
	fi
	open=$(awk '
		/^#+[[:space:]]/ { inside = ($0 ~ /^##[[:space:]]+Breakdown[[:space:]]*$/); next }
		inside && /^([-*+]|[0-9]+[.)])[ \t]+\[ \]/ { print }
	' "$dir/progress.md")
	if [ -n "$open" ]; then
		problems="${problems}Unticked items in $task/progress.md:
$open
"
	fi
done
[ -z "$problems" ] && exit 0
block "Do not finish yet. Finish or report what is blocking each item below, then stop.

$problems"
