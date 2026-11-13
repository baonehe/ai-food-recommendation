#!/bin/sh
# usage: hook-block-log.sh <hook> <path-or-command>
# Appends one line, "<UTC time>	<hook>	<detail>", to hook-blocks.tsv in the
# developer layer, beside skill-usage.tsv. A hook calls it each time it denies a
# call. It always exits 0, so a failed write never changes the hook's decision.
set -u

[ $# -eq 2 ] || exit 0
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd) || exit 0
HOME_DIR=$(sh "$SCRIPTS/growth-home.sh" --path 2>/dev/null) || exit 0
mkdir -p "$HOME_DIR" 2>/dev/null || exit 0
detail=$(printf '%s' "$2" | tr '\n\t' '  ' | cut -c 1-240)
{ printf '%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$1" "$detail" >> "$HOME_DIR/hook-blocks.tsv"; } 2>/dev/null || true
exit 0
