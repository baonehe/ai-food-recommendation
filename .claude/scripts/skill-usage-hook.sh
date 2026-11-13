#!/bin/sh
set -u

INPUT=$(cat)

case ",$(sh "$(dirname -- "$0")/disabled-list.sh" hook "${1:-.}" 2>/dev/null)," in *,skill-usage,*) exit 0 ;; esac

[ $# -eq 1 ] || exit 0
PROJECT=$(CDPATH= cd -P -- "$1" 2>/dev/null && pwd) || exit 0

SKILL=$(printf '%s' "$INPUT" | sed -n 's/.*"skill" *: *"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$SKILL" ] || exit 0

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
HOME_DIR=$(sh "$SCRIPTS/growth-home.sh" --path 2>/dev/null) || exit 0
mkdir -p "$HOME_DIR" 2>/dev/null || exit 0
{ printf '%s\t%s\t%s\n' "$(date +%F)" "$PROJECT" "$SKILL" >> "$HOME_DIR/skill-usage.tsv"; } 2>/dev/null || true
exit 0
