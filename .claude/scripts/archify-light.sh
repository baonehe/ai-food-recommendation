#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: archify-light.sh <in.svg> <out.svg>" >&2; exit 2; }
IN=$1
OUT=$2

[ -f "$IN" ] || { echo "archify-light.sh: no such file: $IN" >&2; exit 1; }

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

awk '
	!done && (i = index($0, "<svg")) > 0 {
		pre = substr($0, 1, i - 1)
		rest = substr($0, i)
		j = index(rest, ">")
		if (j == 0) { print; next }
		tag = substr(rest, 1, j)
		gsub(/ data-theme="[^"]*"/, "", tag)
		sub(/^<svg/, "<svg data-theme=\"light\"", tag)
		print pre tag substr(rest, j + 1)
		done = 1
		next
	}
	{ print }
' "$IN" > "$tmp"

grep -q '<svg data-theme="light"' "$tmp" || {
	echo "archify-light.sh: no root <svg> start tag in $IN" >&2
	exit 1
}

cat "$tmp" > "$OUT"
