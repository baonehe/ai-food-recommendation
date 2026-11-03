#!/bin/sh
set -eu

[ $# -eq 0 ] || { echo "usage: html-export-check.sh" >&2; exit 2; }

# crossnote is pinned because the skill calls its library API, which has no
# stability promise.
PIN=0.9.41
HOME_DIR=${BAOOS_HOME:-${HOME:-}/.baoos}
PREFIX="$HOME_DIR/html-export"
PKG="$PREFIX/node_modules/crossnote/package.json"

install_hint() {
	echo
	echo "Install it once (about 620 MB, outside every project):"
	echo "  → npm install --prefix \"$PREFIX\" crossnote@$PIN"
}

if ! command -v node >/dev/null 2>&1; then
	echo "✗ node is not on PATH. bao-convert-to-html runs on Node.js."
	install_hint
	exit 1
fi

if [ ! -f "$PKG" ]; then
	echo "✗ crossnote is not installed in $PREFIX."
	install_hint
	exit 1
fi

version=$(sed -n 's/.*"version" *: *"\([^"]*\)".*/\1/p' "$PKG" | head -n 1)
if [ "$version" != "$PIN" ]; then
	echo "✗ crossnote $version is installed in $PREFIX; bao-convert-to-html is pinned to $PIN."
	install_hint
	exit 1
fi

echo "✓ crossnote $PIN found in $PREFIX"
exit 0
