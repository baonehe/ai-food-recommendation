#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: quick-gate.sh <project-dir>" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
cd "$PROJECT"

git rev-parse --verify --quiet HEAD >/dev/null 2>&1 || {
	echo "✗ not a git repository with a commit: $PROJECT" >&2
	exit 2
}

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

git -c core.quotePath=false diff --name-only HEAD -- . ':(exclude)knowledge-base' > "$TMP/tracked"
git -c core.quotePath=false diff --name-only --diff-filter=A HEAD -- . ':(exclude)knowledge-base' > "$TMP/added"
git -c core.quotePath=false ls-files -o --exclude-standard -- . ':(exclude)knowledge-base' > "$TMP/untracked"

cat "$TMP/added" "$TMP/untracked" | sort -u | while IFS= read -r p; do
	[ -n "$p" ] || continue
	if sh "$CLAUDE_DIR/scripts/test-path.sh" "$p"; then printf '%s\n' "$p"; fi
done > "$TMP/exempt"

cat "$TMP/tracked" "$TMP/untracked" | sort -u | grep -vxFf "$TMP/exempt" > "$TMP/paths" || true
grep -vxFf "$TMP/exempt" "$TMP/untracked" > "$TMP/counted" || true

set -- . ':(exclude)knowledge-base'
while IFS= read -r p; do
	set -- "$@" ":(exclude,literal)$p"
done < "$TMP/exempt"

refused=0
refuse() { printf '✗ %s\n' "$1"; refused=1; }

max_files=$(sh "$CLAUDE_DIR/scripts/quick-config.sh" "$PROJECT" max-files) || exit 1
domains=$(sh "$CLAUDE_DIR/scripts/quick-config.sh" "$PROJECT" sensitive-domains) || exit 1
if [ -n "$max_files" ]; then
	files=$(awk 'NF { n++ } END { print n + 0 }' "$TMP/paths")
	if [ "$files" -gt "$max_files" ]; then
		source=$(sh "$CLAUDE_DIR/scripts/quick-config.sh" --source "$PROJECT" max-files) || exit 1
		refuse "$files files changed, max-files in $source is $max_files"
	fi
fi
printf '%s\n' "$domains" | tr ' \t' '\n' | sed '/^$/d' > "$TMP/domains"

# baozi.base is HEAD for this run only, so risk-areas.sh reads the uncommitted
# diff. Env config needs git 2.31.
risky=$(GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=baozi.base GIT_CONFIG_VALUE_0=HEAD \
	BAOZI_HOME="$TMP/home" sh "$CLAUDE_DIR/scripts/risk-areas.sh" "$PROJECT" 2>/dev/null |
	grep -xFf "$TMP/domains" | tr '\n' ' ' | sed 's/ $//' | sed 's/ /, /g') || risky=''
[ -z "$risky" ] || refuse "the diff touches the $risky domain, which needs the full chain"

field() {
	sed -n "s/^$1:[[:space:]]*//p" "$PROJECT/knowledge-base/CONVENTIONS.md" 2>/dev/null |
		head -n 1 | sed 's/[[:space:]]*$//; s/^_*$//'
}

max_lines=$(field 'Quick max lines')
case "$max_lines" in
'') ;;
*[!0-9]*) refuse "Quick max lines in CONVENTIONS.md is not a number: $max_lines" ;;
*)
	lines=$(git diff --numstat HEAD -- "$@" | awk '{ n += $1 + $2 } END { print n + 0 }')
	while IFS= read -r u; do
		[ -n "$u" ] || continue
		lines=$((lines + $(grep -c '' -- "$u" || true)))
	done < "$TMP/counted"
	[ "$lines" -le "$max_lines" ] || refuse "$lines lines changed, Quick max lines is $max_lines"
	;;
esac

globs=$(field 'Quick paths')
if [ -n "$globs" ]; then
	while IFS= read -r p; do
		[ -n "$p" ] || continue
		ok=0
		set -f
		for g in $globs; do
			set +f
			# shellcheck disable=SC2254
			case "$p" in $g) ok=1; break ;; esac
		done
		set +f
		[ "$ok" -eq 1 ] || refuse "$p matches none of Quick paths: $globs"
	done < "$TMP/paths"
fi

exit "$refused"
