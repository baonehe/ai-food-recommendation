#!/bin/sh
set -eu

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/templates/developer/targets.md"

if [ -z "${BAOOS_HOME:-}" ] && [ -z "${HOME:-}" ]; then
	echo "✗ Blocked: cannot resolve the developer layer." >&2
	echo >&2
	echo "Neither \$BAOOS_HOME nor \$HOME is set." >&2
	echo >&2
	echo "Why this is blocked: /b-learn and /b-growth keep what you learn outside" >&2
	echo "every project, and need a path to put it under." >&2
	echo >&2
	echo "Set \$BAOOS_HOME to a writable path, or export \$HOME, and retry." >&2
	exit 1
fi

HOME_DIR=${BAOOS_HOME:-${HOME:-}/.baoos}

# ~/.developer-os is the default before baoOS 3.0.0. Move it once, so the ledger
# /b-learn already wrote is not left behind under the old name.
if [ -z "${BAOOS_HOME:-}" ] && [ ! -e "$HOME_DIR" ] && [ -d "$HOME/.developer-os" ]; then
	mv "$HOME/.developer-os" "$HOME_DIR"
	echo "→ moved $HOME/.developer-os to $HOME_DIR" >&2
fi

if ! mkdir -p "$HOME_DIR/growth" 2>/dev/null; then
	echo "✗ Blocked: the developer layer is not writable." >&2
	echo >&2
	echo "  $HOME_DIR/growth" >&2
	echo >&2
	echo "Why this is blocked: /b-learn writes lesson-learned.md and the growth" >&2
	echo "ledger under this path; without it there is nowhere to put them." >&2
	echo >&2
	echo "Set \$BAOOS_HOME to a writable path and retry." >&2
	exit 1
fi

# Seeded once, never overwritten, so the developer's own ledger survives.
[ -f "$HOME_DIR/growth/targets.md" ] ||
	sed "s|{{DATE}}|$(date +%F)|g" "$TPL" > "$HOME_DIR/growth/targets.md"

DEV_HOME=$(CDPATH= cd -- "$HOME_DIR" && pwd)
printf '%s\n' "$DEV_HOME"
