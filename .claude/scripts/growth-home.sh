#!/bin/sh
set -eu

usage() {
	echo "usage: growth-home.sh [--path]" >&2
	echo "Prints the developer layer, \$BAOZI_HOME or ~/.baozi, after moving Baozi's own entries out of an old ~/.baoos or ~/.developer-os." >&2
	echo "\$BAOOS_HOME is read when \$BAOZI_HOME is unset." >&2
	echo "Without --path it also creates growth/ and seeds growth/targets.md. --path creates nothing." >&2
	exit 2
}

PATH_ONLY=0
case $# in
0) ;;
1) [ "$1" = --path ] || usage; PATH_ONLY=1 ;;
*) usage ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/templates/developer/targets.md"

if [ -z "${BAOZI_HOME:-}" ] && [ -z "${BAOOS_HOME:-}" ] && [ -z "${HOME:-}" ]; then
	echo "✗ Blocked: cannot resolve the developer layer." >&2
	echo >&2
	echo "Neither \$BAOZI_HOME nor \$HOME is set." >&2
	echo >&2
	echo "Why this is blocked: /baozi-learn keeps what you learn outside" >&2
	echo "every project, and need a path to put it under." >&2
	echo >&2
	echo "Set \$BAOZI_HOME to a writable path, or export \$HOME, and retry." >&2
	exit 1
fi

HOME_DIR=${BAOZI_HOME:-${BAOOS_HOME:-${HOME:-}/.baozi}}

# ~/.developer-os is the default before 3.0.0, and ~/.baoos gave way to ~/.baozi
# in 5.0.0. Both move once, so the ledger /baozi-learn already wrote is not left
# behind under the old name. pet, a Claude Code plugin marketplace that is not
# Baozi's, shares ~/.baoos, so only the entries Baozi wrote move.
if [ -z "${BAOZI_HOME:-}" ] && [ -z "${BAOOS_HOME:-}" ]; then
	OLD_HOME=$HOME/.baoos NEW_HOME=$HOME/.baozi
	if [ ! -e "$NEW_HOME" ] && [ ! -e "$OLD_HOME" ] && [ -d "$HOME/.developer-os" ]; then
		mv "$HOME/.developer-os" "$NEW_HOME"
		echo "→ moved $HOME/.developer-os to $NEW_HOME" >&2
	fi
	if [ -d "$OLD_HOME" ]; then
		for entry in feedback feedback.yml growth html-export markdownlint orca source; do
			[ -e "$OLD_HOME/$entry" ] || [ -L "$OLD_HOME/$entry" ] || continue
			[ ! -e "$NEW_HOME/$entry" ] || continue
			mkdir -p "$NEW_HOME"
			mv "$OLD_HOME/$entry" "$NEW_HOME/$entry"
			echo "→ moved $OLD_HOME/$entry to $NEW_HOME/$entry" >&2
		done
		rmdir "$OLD_HOME" 2>/dev/null || true
	fi
fi

if [ "$PATH_ONLY" -eq 1 ]; then
	printf '%s\n' "$HOME_DIR"
	exit 0
fi

if ! mkdir -p "$HOME_DIR/growth" 2>/dev/null; then
	echo "✗ Blocked: the developer layer is not writable." >&2
	echo >&2
	echo "  $HOME_DIR/growth" >&2
	echo >&2
	echo "Why this is blocked: /baozi-learn writes lesson-learned.md and the growth" >&2
	echo "ledger under this path; without it there is nowhere to put them." >&2
	echo >&2
	echo "Set \$BAOZI_HOME to a writable path and retry." >&2
	exit 1
fi

# Seeded once, never overwritten, so the developer's own ledger survives.
[ -f "$HOME_DIR/growth/targets.md" ] ||
	sed "s|{{DATE}}|$(date +%F)|g" "$TPL" > "$HOME_DIR/growth/targets.md"

DEV_HOME=$(CDPATH= cd -- "$HOME_DIR" && pwd)
printf '%s\n' "$DEV_HOME"
