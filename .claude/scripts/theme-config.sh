#!/bin/sh
# The resolution order mirrors MPE 0.8.30's own logic in out/native/extension.js.
# A theme written anywhere else is never read by MPE.
set -eu

if [ -n "${BAOOS_CROSSNOTE:-}" ]; then
	DIR=$BAOOS_CROSSNOTE
elif [ -n "${XDG_CONFIG_HOME:-}" ]; then
	DIR="$XDG_CONFIG_HOME/crossnote"
elif [ -n "${HOME:-}" ]; then
	DIR="$HOME/.local/state/crossnote"
else
	echo "✗ Blocked: cannot resolve the preview config directory." >&2
	echo >&2
	echo "None of \$BAOOS_CROSSNOTE, \$XDG_CONFIG_HOME, or \$HOME is set." >&2
	echo >&2
	echo "Why this is blocked: the visual theme is installed into your own" >&2
	echo "Markdown Preview Enhanced config, not into any project. Without one" >&2
	echo "of those variables there is nowhere to put it." >&2
	echo >&2
	echo "Set \$BAOOS_CROSSNOTE to a writable path and retry." >&2
	exit 1
fi

if ! mkdir -p "$DIR" 2>/dev/null; then
	echo "✗ Blocked: the preview config directory is not writable." >&2
	echo >&2
	echo "  $DIR" >&2
	echo >&2
	echo "Why this is blocked: theme-install.sh writes style.less and config.js" >&2
	echo "under this path; without write access the theme cannot be installed." >&2
	echo >&2
	echo "Set \$BAOOS_CROSSNOTE to a writable path and retry." >&2
	exit 1
fi

ABS=$(CDPATH= cd -- "$DIR" && pwd)
printf '%s\n' "$ABS"
