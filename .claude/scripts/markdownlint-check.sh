#!/bin/sh
set -eu

[ $# -ge 1 ] || { echo "usage: markdownlint-check.sh <file.md>..." >&2; exit 2; }

PIN=0.23.3
SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CONFIG="$(CDPATH= cd -- "$SCRIPTS/../rules" && pwd)/baozi.markdownlint.jsonc"
HOME_DIR=$(sh "$SCRIPTS/growth-home.sh" --path) || exit 2
# The pinned copy wins over one on PATH, so the rule set matches the config.
# MD060 needs markdownlint 0.39 or later.
PREFIX="$HOME_DIR/markdownlint"

if [ -x "$PREFIX/node_modules/.bin/markdownlint-cli2" ]; then
	BIN="$PREFIX/node_modules/.bin/markdownlint-cli2"
elif command -v markdownlint-cli2 >/dev/null 2>&1; then
	BIN=markdownlint-cli2
else
	{
		echo "✗ markdownlint-cli2 not found in $PREFIX or on PATH."
		echo
		echo "Install it once, outside every project:"
		echo "  → npm install --prefix \"$PREFIX\" markdownlint-cli2@$PIN"
	} >&2
	exit 2
fi

found=0
for f in "$@"; do
	# The linter prints paths relative to the working directory, so only a single
	# file's output can be renamed back. The leading colon stops it reading f as a glob.
	rc=0
	out=$("$BIN" --no-globs --config "$CONFIG" ":$f" 2>&1 >/dev/null) || rc=$?
	case "$rc" in
	0) ;;
	1)
		found=1
		printf '%s\n' "$out" | F="$f" awk '
			match($0, /:[0-9]+(:[0-9]+)? (error|warning) MD[0-9]+\/[^ \/]+/) {
				hit = substr($0, RSTART + 1, RLENGTH - 1)
				split(hit, p, " ")
				split(p[1], n, ":")
				rule = p[3]
				detail = substr($0, RSTART + RLENGTH)
				sub(/^[^ ]* /, "", detail)
				print ENVIRON["F"] ":" n[1] ": " rule ": " detail
			}
		'
		;;
	*)
		printf '%s\n' "$out" >&2
		exit 2
		;;
	esac
done

exit "$found"
