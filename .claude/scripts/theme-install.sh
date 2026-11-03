#!/bin/sh
# When either file's shape cannot be trusted, nothing is written and the script
# exits 1, so a developer's own config is never damaged by a guess.
set -eu

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TPL="$CLAUDE_DIR/templates/theme"
VERSION=$(cat "$CLAUDE_DIR/VERSION" 2>/dev/null || echo unknown)

OPEN='/* >>> baoos theme, managed, do not edit inside this block <<< */'
CLOSE='/* <<< baoos theme <<< */'
STAMP="/* baoos-theme-version: $VERSION */"

CHECK=0
if [ "${1:-}" = "--check" ]; then
	CHECK=1
	shift
fi
[ $# -eq 0 ] || { echo "usage: theme-install.sh [--check]" >&2; exit 2; }

CFG=$(sh "$CLAUDE_DIR/scripts/theme-config.sh")

STYLE="$CFG/style.less"
CONFJS="$CFG/config.js"

if [ "$CHECK" -eq 1 ]; then
	rc=0
	for f in "$STYLE" "$CONFJS"; do
		if [ ! -f "$f" ]; then
			printf '✗ missing: %s\n' "$f"
			rc=1
		elif ! grep -qF "$STAMP" "$f"; then
			printf '✗ stale or absent theme block: %s\n' "$f"
			rc=1
		fi
	done
	[ "$rc" -eq 0 ] && printf '✓ theme is current (%s)\n' "$VERSION"
	exit "$rc"
fi

# "developer-os theme" is the marker before baoOS 3.0.0. Matching it too means an
# upgrade replaces the old block, so no second theme is appended after it.
strip_block() {
	awk '
		index($0, ">>> baoos theme") || index($0, ">>> developer-os theme") { skip = 1; next }
		index($0, "<<< baoos theme") || index($0, "<<< developer-os theme") { skip = 0; next }
		!skip { print }
	' "$1"
}

# strip_block's toggle cannot know the block never closed, and would swallow
# every line after the opener. Exit status 0 means "unbalanced found".
block_unbalanced() {
	awk '
		index($0, ">>> baoos theme") || index($0, ">>> developer-os theme") { open = 1 }
		index($0, "<<< baoos theme") || index($0, "<<< developer-os theme") { open = 0 }
		END { if (open) exit 0; exit 1 }
	' "$1"
}

# Both files are validated before either is written, so a failure here leaves
# both untouched.
for f in "$STYLE" "$CONFJS"; do
	if [ -f "$f" ] && [ -s "$f" ] && block_unbalanced "$f"; then
		{
			echo "✗ Blocked: $f has an unterminated theme block."
			echo
			echo "It has an opening theme marker with no matching closing"
			echo "marker, likely left behind by an interrupted write."
			echo "Writing here would have to guess where the block should"
			echo "end, and could discard real content that follows it."
			echo
			echo "Remove the incomplete block (or the file), or complete it"
			echo "by hand so it has a matching closing marker, then retry."
		} >&2
		exit 1
	fi
done

if [ -f "$CONFJS" ] && [ -s "$CONFJS" ] && ! grep -q '^[[:space:]]*({' "$CONFJS"; then
	{
		echo "✗ Blocked: $CONFJS does not look like an MPE config.js. No"
		echo "line matches an opening object literal (\"({\")."
		echo
		echo "Refusing to overwrite content whose shape is not recognised."
		echo
		echo "Remove the file to let the theme create a fresh one, or add"
		echo "the theme block to it by hand."
	} >&2
	exit 1
fi

tmp_style="$STYLE.tmp.$$"
blk="$CFG/.theme-block.$$"
tmp_conf="$CONFJS.tmp.$$"
stripped="$CONFJS.stripped.$$"
trap 'rm -f "$tmp_style" "$blk" "$tmp_conf" "$stripped"' EXIT

{
	[ -f "$STYLE" ] && strip_block "$STYLE"
	printf '%s\n%s\n' "$OPEN" "$STAMP"
	cat "$TPL/style.less"
	printf '%s\n' "$CLOSE"
} > "$tmp_style"
mv "$tmp_style" "$STYLE"
printf '✓ theme written: %s\n' "$STYLE"

# The block goes right after the `({` line, which is valid wherever the
# object's other keys sit. JS tolerates a trailing comma.
{
	printf '%s\n%s\n' "$OPEN" "$STAMP"
	cat "$TPL/mermaid.js"
	printf '%s\n' "$CLOSE"
} > "$blk"

if [ -f "$CONFJS" ] && [ -s "$CONFJS" ]; then
	strip_block "$CONFJS" > "$stripped"
	n=$(grep -n '^[[:space:]]*({' "$stripped" | head -1 | cut -d: -f1)
	{
		head -n "$n" "$stripped"
		cat "$blk"
		tail -n +"$((n + 1))" "$stripped"
	} > "$tmp_conf"
else
	{
		printf '({\n'
		cat "$blk"
		printf '})\n'
	} > "$tmp_conf"
fi
mv "$tmp_conf" "$CONFJS"
printf '✓ theme written: %s\n' "$CONFJS"

echo "→ Reopen the Markdown preview tab. If diagrams look unstyled, run"
echo "  Developer: Reload Window. config.js is read once at startup."
