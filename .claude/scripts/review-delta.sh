#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: review-delta.sh <project-dir> <task-name> [--paths | --diff | --snapshot | --carry]

Prints "<mode><TAB><base>". Mode is delta when the task's review.md records a
Commit that is an ancestor of HEAD, and the base is that commit. Mode is full
otherwise, and the base is the task's start commit that base-ref.sh --start
gives when it lies above the fork point base-ref.sh gives, or that fork point.

When that review.md also records a Tree that exists, the base is that tree and
a third field, tree, follows it. A Tree is a snapshot of the working tree taken
when the round ran, so fixes still uncommitted do not stay in the next delta.
A review.md with no Tree, or one whose Tree is gone, uses its Commit.

--paths prints the files changed since the base, one per line, leaving out
knowledge-base/tasks/ and the review page. With a commit base it is git diff
--name-only plus the untracked files. With a tree base it compares the base to
a fresh snapshot of the working tree.

--diff prints the changes since the base as a patch, from the same comparison
as --paths.

--snapshot prints the id of a tree holding the working tree as it stands, made
with a temporary index so the real index is untouched. knowledge-base/tasks/
and the review page are left out. Write it in review.md as the Tree field.

--carry prints every finding under its grade heading, with its checkbox and
markers preserved. A finding without a raised marker gets the header Round,
or 1 when there is no Round. A missing review.md prints nothing. Run this
before task-doc.sh replaces the report.

Exit codes: 0 printed · 1 not a git repository · 2 usage · 3 no base found
EOF
}

case "${1:-}" in
-h|--help) usage; exit 0 ;;
esac

ACTION=mode
case $# in
2) ;;
3)
	case "$3" in
	--paths) ACTION=paths ;;
	--diff) ACTION=diff ;;
	--snapshot) ACTION=snapshot ;;
	--carry) ACTION=carry ;;
	*) usage >&2; exit 2 ;;
	esac
	;;
*) usage >&2; exit 2 ;;
esac

case "$2" in
*/*|*..*) echo "✗ task name must not contain '/' or '..': $2" >&2; exit 2 ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REVIEW="$PROJECT/knowledge-base/tasks/$2/review.md"

if [ "$ACTION" = carry ]; then
	[ -f "$REVIEW" ] || exit 0
	awk -v source=1 -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW" |
		awk -F'\t' '
		$1 == "SOURCE" {
			if ($3 != grade) {
				grade = $3
				name = grade == "🔴" ? "Blocking" : (grade == "🟡" ? "Should fix" : "Suggestion")
				print "## " grade " " name
			}
			line = $0
			sub(/^SOURCE\t[^\t]*\t[^\t]*\t[^\t]*\t[^\t]*\t/, "", line)
			if (line !~ /·[ \t]*raised in round[ \t]+[0-9]+/) line = line " · raised in round " $5
			print line
		}'
	exit 0
fi

cd "$PROJECT"

PAGES=$(sh "$CLAUDE_DIR/scripts/pages-config.sh" "$PROJECT" dir 2>/dev/null) || PAGES=''
PAGES=${PAGES%/}

snapshot() {
	snap_dir=$(mktemp -d)
	if [ -n "$PAGES" ] && ! git check-ignore -q -- "$PAGES/review"; then
		GIT_INDEX_FILE="$snap_dir/index" git add -A -- . ':(exclude)knowledge-base/tasks' ":(exclude)$PAGES/review" || { rm -rf "$snap_dir"; return 1; }
	else
		GIT_INDEX_FILE="$snap_dir/index" git add -A -- . ':(exclude)knowledge-base/tasks' || { rm -rf "$snap_dir"; return 1; }
	fi
	snap_rc=0
	GIT_INDEX_FILE="$snap_dir/index" git write-tree || snap_rc=$?
	rm -rf "$snap_dir"
	return "$snap_rc"
}

if [ "$ACTION" = snapshot ]; then
	snapshot
	exit 0
fi

mode=full
base=""
kind=commit
if [ -f "$REVIEW" ]; then
	parsed=$(awk -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW")
	recorded=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "COMMIT" { print $2; exit }')
	tree=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "TREE" { print $2; exit }')
	if [ -n "$recorded" ] && git rev-parse --verify --quiet "$recorded^{commit}" >/dev/null 2>&1 &&
		git merge-base --is-ancestor "$recorded" HEAD 2>/dev/null; then
		mode=delta
		base=$(git rev-parse "$recorded^{commit}")
		if [ -n "$tree" ] && git rev-parse --verify --quiet "$tree^{tree}" >/dev/null 2>&1; then
			kind=tree
			base=$(git rev-parse "$tree^{tree}")
		fi
	fi
fi

if [ "$mode" = full ]; then
	rc=0
	found=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" "$PROJECT" "$2" 2>/dev/null) || rc=$?
	if [ "$rc" -ne 0 ]; then
		sh "$CLAUDE_DIR/scripts/base-ref.sh" "$PROJECT" "$2" >/dev/null || exit "$?"
	fi
	base=$(printf '%s' "$found" | cut -f 1)
	start=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" --start "$PROJECT" "$2" 2>/dev/null) || start=""
	if [ -n "$start" ] && [ "$start" != "$base" ] &&
		git merge-base --is-ancestor "$base" "$start" 2>/dev/null; then
		base=$start
	fi
fi

if [ "$ACTION" = mode ]; then
	if [ "$kind" = tree ]; then
		printf '%s\t%s\ttree\n' "$mode" "$base"
	else
		printf '%s\t%s\n' "$mode" "$base"
	fi
	exit 0
fi

skip=${PAGES:+$PAGES/review/}

if [ "$kind" = tree ]; then
	now=$(snapshot)
	if [ "$ACTION" = diff ]; then
		git -c core.quotePath=false diff "$base" "$now"
		exit 0
	fi
	git -c core.quotePath=false diff --name-only "$base" "$now" | grep -v '^knowledge-base/tasks/' |
		awk -v skip="$skip" 'skip == "" || index($0, skip) != 1' | sort -u || true
	exit 0
fi

if [ "$ACTION" = diff ]; then
	if [ -n "$PAGES" ]; then
		git -c core.quotePath=false diff "$base" -- . ':(exclude)knowledge-base/tasks' ":(exclude)$PAGES/review"
	else
		git -c core.quotePath=false diff "$base" -- . ':(exclude)knowledge-base/tasks'
	fi
	exit 0
fi

{
	git -c core.quotePath=false diff --name-only "$base"
	git -c core.quotePath=false ls-files --others --exclude-standard
} | sed 's/^"\(.*\)"$/\1/' | grep -v '^knowledge-base/tasks/' |
	awk -v skip="$skip" 'skip == "" || index($0, skip) != 1' | sort -u || true
