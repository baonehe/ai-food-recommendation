#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: review-delta.sh <project-dir> <task-name> [--paths]

Prints "<mode><TAB><base>". Mode is delta when the task's review.md records a
Commit that is an ancestor of HEAD, and the base is that commit. Mode is full
otherwise, and the base is the one base-ref.sh gives.

--paths prints the files changed since the base, one per line: git diff
--name-only plus the untracked files, leaving out knowledge-base/tasks/.

Exit codes: 0 printed · 1 not a git repository · 2 usage · 3 no base found
EOF
}

case "${1:-}" in
-h|--help) usage; exit 0 ;;
esac

PATHS=0
case $# in
2) ;;
3) [ "$3" = "--paths" ] || { usage >&2; exit 2; }; PATHS=1 ;;
*) usage >&2; exit 2 ;;
esac

case "$2" in
*/*|*..*) echo "✗ task name must not contain '/' or '..': $2" >&2; exit 2 ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REVIEW="$PROJECT/knowledge-base/tasks/$2/review.md"

cd "$PROJECT"

mode=full
base=""
if [ -f "$REVIEW" ]; then
	recorded=$(awk -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW" | awk -F'\t' '$1 == "COMMIT" { print $2; exit }')
	if [ -n "$recorded" ] && git rev-parse --verify --quiet "$recorded^{commit}" >/dev/null 2>&1 &&
		git merge-base --is-ancestor "$recorded" HEAD 2>/dev/null; then
		mode=delta
		base=$(git rev-parse "$recorded^{commit}")
	fi
fi

if [ "$mode" = full ]; then
	rc=0
	found=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" "$PROJECT" "$2" 2>/dev/null) || rc=$?
	if [ "$rc" -ne 0 ]; then
		sh "$CLAUDE_DIR/scripts/base-ref.sh" "$PROJECT" "$2" >/dev/null || exit "$?"
	fi
	base=$(printf '%s' "$found" | cut -f 1)
fi

if [ "$PATHS" -eq 0 ]; then
	printf '%s\t%s\n' "$mode" "$base"
	exit 0
fi

{
	git diff --name-only "$base"
	git ls-files --others --exclude-standard
} | grep -v '^knowledge-base/tasks/' | sort -u || true
