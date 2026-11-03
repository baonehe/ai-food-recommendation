#!/bin/sh
if [ "${1:-}" = --help ]; then
	echo "usage: test-path.sh <path>"
	exit 0
fi
[ $# -eq 1 ] && [ -n "$1" ] || { echo "usage: test-path.sh <path>" >&2; exit 2; }

case "/$1/" in
	*/test/*|*/tests/*|*/spec/*|*/__tests__/*) exit 0 ;;
esac
case "${1##*/}" in
	*.test.*|*.spec.*|*_test.*) exit 0 ;;
esac
exit 1
