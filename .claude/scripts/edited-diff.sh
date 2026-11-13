#!/bin/sh
# usage: edited-diff.sh <project-dir> [--upstream] [file]
#
# Prints a unified diff of the copy an edit started from against the project's
# copy, for one file Baozi ships or for every such file the project edited. That
# patch holds only the project's own change. A file is named relative to
# .claude/, with or without the .claude/ prefix. A file that equals the
# checkout's last commit is no edit.
#
# With --upstream, prints the copy an edit started from against the checkout's
# last commit instead, which is what Baozi changed since.
#
# The starting copy is the one .claude/.baozi-sums records. An upgrade keeps
# that line for a file it keeps, so it still names the copy before the edit.
# The copy comes from the Baozi checkout: the commit in .claude/.baozi-commit
# first, then the last commit, then the working tree, then each commit that
# touched the file. A copy counts only when its checksum matches.
#
# Exit codes: 0 diffs printed, 1 a starting copy is not reachable or no
# checksums exist, 2 usage error or a file Baozi never shipped.
set -eu

usage() {
	echo "usage: edited-diff.sh <project-dir> [--upstream] [file]" >&2
	exit 2
}

fail() {
	echo "✗ $1" >&2
	exit 1
}

[ $# -ge 1 ] && [ $# -le 3 ] || usage
case "$1" in -*) usage ;; esac
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
shift
ONE=''
UPSTREAM=0
for arg in "$@"; do
	case "$arg" in
	--upstream) UPSTREAM=1 ;;
	-*) usage ;;
	*) [ -z "$ONE" ] || usage; ONE=${arg#.claude/} ;;
	esac
done

DEST="$PROJECT/.claude"
REC=.baozi
[ -f "$DEST/.baozi-files" ] || [ ! -f "$DEST/.baoos-files" ] || REC=.baoos
RECORD="$DEST/$REC-files"
SUMS="$DEST/$REC-sums"
[ -f "$DEST/VERSION" ] || fail "Baozi is not installed in $PROJECT"
[ -f "$RECORD" ] || fail "the last install recorded no files, so no copy is known to be Baozi's"
[ -f "$SUMS" ] || fail "the last install recorded no checksums, so an edit cannot be told from a Baozi change"

if [ -n "${BAOZI_SOURCE:-}${BAOOS_SOURCE:-}" ]; then
	SRC=${BAOZI_SOURCE:-${BAOOS_SOURCE:-}}
else
	DEV_HOME=$(sh "$(dirname -- "$0")/growth-home.sh" --path) || fail "the developer layer cannot be resolved"
	if [ -f "$DEV_HOME/source" ]; then
		SRC=$(cat "$DEV_HOME/source")
	else
		echo "✗ No Baozi checkout is recorded, so the installed copy cannot be read." >&2
		echo "Record it once, then retry:" >&2
		echo "  sh .claude/scripts/upgrade.sh --source <path to the Baozi checkout>" >&2
		exit 1
	fi
fi
[ -d "$SRC/.claude" ] || fail "$SRC is not a Baozi checkout"

set -f
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

INSTALLED_COMMIT=''
[ ! -f "$DEST/.baozi-commit" ] || INSTALLED_COMMIT=$(cat "$DEST/.baozi-commit")

sum_of() {
	awk -v f="$1" '{ n = $0; sub(/^[0-9]+ [0-9]+ /, "", n); if (n == f) { print $1 " " $2; exit } }' "$SUMS"
}

try_copy() {
	[ -f "$WORK/try" ] || return 1
	[ "$(cksum < "$WORK/try" | awk '{ print $1 " " $2 }')" = "$want" ]
}

installed_copy() {
	f=$1
	want=$(sum_of "$f")
	[ -n "$want" ] || return 1
	for rev in "$INSTALLED_COMMIT" HEAD; do
		[ -n "$rev" ] || continue
		rm -f "$WORK/try"
		git -C "$SRC" show "$rev:.claude/$f" > "$WORK/try" 2>/dev/null || continue
		if try_copy; then cp "$WORK/try" "$WORK/orig"; return 0; fi
	done
	if [ -f "$SRC/.claude/$f" ]; then
		cp "$SRC/.claude/$f" "$WORK/try"
		if try_copy; then cp "$WORK/try" "$WORK/orig"; return 0; fi
	fi
	for rev in $(git -C "$SRC" log --format=%H -- ".claude/$f" 2>/dev/null); do
		rm -f "$WORK/try"
		git -C "$SRC" show "$rev:.claude/$f" > "$WORK/try" 2>/dev/null || continue
		if try_copy; then cp "$WORK/try" "$WORK/orig"; return 0; fi
	done
	return 1
}

latest_copy() {
	rm -f "$WORK/head"
	if git -C "$SRC" show "HEAD:.claude/$1" > "$WORK/head" 2>/dev/null; then return 0; fi
	rm -f "$WORK/head"
	[ -f "$SRC/.claude/$1" ] || return 1
	cp "$SRC/.claude/$1" "$WORK/head"
}

edited() {
	while IFS= read -r line; do
		f=${line#* }
		f=${f#* }
		grep -qxF -- "$f" "$RECORD" || continue
		[ -f "$DEST/$f" ] || continue
		[ "$(cd "$DEST" && cksum -- "$f")" = "$line" ] && continue
		if latest_copy "$f" && cmp -s "$WORK/head" "$DEST/$f"; then continue; fi
		printf '%s\n' "$f"
	done < "$SUMS"
}

if [ -n "$ONE" ]; then
	grep -qxF -- "$ONE" "$RECORD" || { echo "✗ .claude/$ONE is not a file Baozi ships in this project" >&2; exit 2; }
	edited > "$WORK/edited"
	if ! grep -qxF -- "$ONE" "$WORK/edited"; then
		echo "Not edited: .claude/$ONE matches the installed copy."
		exit 0
	fi
	printf '%s\n' "$ONE" > "$WORK/list"
else
	edited > "$WORK/list"
	if [ ! -s "$WORK/list" ]; then
		echo "No edited files: every file Baozi ships matches the installed copy."
		exit 0
	fi
fi

lost=0
while IFS= read -r f; do
	if installed_copy "$f"; then
		echo
		if [ "$UPSTREAM" -eq 0 ]; then
			diff -u -L "installed/$f" -L "project/$f" "$WORK/orig" "$DEST/$f" || true
		elif ! latest_copy "$f"; then
			echo "Baozi no longer ships .claude/$f in the checkout's last commit."
		elif cmp -s "$WORK/orig" "$WORK/head"; then
			echo "No upstream change: .claude/$f matches the copy the edit started from."
		else
			diff -u -L "installed/$f" -L "upstream/$f" "$WORK/orig" "$WORK/head" || true
		fi
	else
		echo "✗ The starting copy of .claude/$f is not reachable in $SRC." >&2
		echo "  No commit of the checkout holds a copy that matches the checksum in .claude/.baozi-sums." >&2
		lost=1
	fi
done < "$WORK/list"
exit "$lost"
