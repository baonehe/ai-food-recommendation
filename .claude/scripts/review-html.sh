#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: review-html.sh <project-dir> <task-name>

Writes a task's review.md as an HTML page that shows each finding beside its
line in the diff. The page goes to <folder>/review/<task-name>.html, where
<folder> is what pages-config.sh prints for dir. Prints that path.

The diff runs from the task's base, which base-ref.sh names, to the working
tree, and adds each untracked file. knowledge-base/tasks and <folder>/review
are left out. Each file shows at most 400 rows and the page at most 3000.

review.md stays the owner of every finding. The page is derived, so tick a
finding in review.md and run this again. Nobody edits the page by hand.

Exit 0 written, 1 review.md is missing or a script it needs failed,
2 bad argument, 3 review.md is malformed.
EOF
}

bad() {
	echo "review-html.sh: $1" >&2
	usage >&2
	exit 2
}

case "${1:-}" in
	--help)
		usage
		exit 0
		;;
esac

[ $# -eq 2 ] || bad "expected <project-dir> <task-name>"

TASK=$2
case "$TASK" in
	'' | */* | *..*) bad "task name must not be empty or contain '/' or '..': $TASK" ;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || bad "no such project folder: $1"
REVIEW="$PROJECT/knowledge-base/tasks/$TASK/review.md"

if [ ! -f "$REVIEW" ]; then
	echo "review-html.sh: $TASK has no review.md. Run /baozi-review first." >&2
	exit 1
fi

WORK=$(mktemp -d)
TMPPAGE=""
trap 'rm -rf "$WORK"; [ -z "$TMPPAGE" ] || rm -f "$TMPPAGE"' EXIT

awk -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW" > "$WORK/parsed.txt"

if grep -q "^BAD$(printf '\t')" "$WORK/parsed.txt"; then
	echo "review-html.sh: review.md has a finding in the wrong form, so no page was written." >&2
	echo "Run sh .claude/scripts/review-gate.sh . $TASK to see each one." >&2
	exit 3
fi

if ! FOLDER=$(sh "$CLAUDE_DIR/scripts/pages-config.sh" "$PROJECT" dir); then
	exit 1
fi
while [ "$FOLDER" != "${FOLDER%/}" ]; do FOLDER=${FOLDER%/}; done

if ! BASELINE=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" "$PROJECT" "$TASK"); then
	exit 1
fi
BASE=$(printf '%s\n' "$BASELINE" | cut -f1)
BASEREF=$(printf '%s\n' "$BASELINE" | cut -f2)

cd "$PROJECT"

GIT="git -c core.quotepath=false"
if ! $GIT diff --no-color --no-ext-diff -U3 --relative --src-prefix=a/ --dst-prefix=b/ "$BASE" -- . ":(exclude)knowledge-base/tasks" ":(exclude)$FOLDER/review" > "$WORK/diff.txt"; then
	echo "review-html.sh: git diff against $BASE failed" >&2
	exit 1
fi

$GIT ls-files --others --exclude-standard -- . > "$WORK/untracked-all.txt"
: > "$WORK/untracked.txt"
while IFS= read -r f; do
	case "$f" in
		knowledge-base/tasks/* | "$FOLDER"/review/*) continue ;;
	esac
	printf '%s\n' "$f" >> "$WORK/untracked.txt"
	rc=0
	$GIT diff --no-index --no-color --no-ext-diff -U3 --src-prefix=a/ --dst-prefix=b/ -- /dev/null "$f" >> "$WORK/diff.txt" || rc=$?
	if [ "$rc" -gt 1 ]; then
		echo "review-html.sh: git diff of $f failed" >&2
		exit 1
	fi
done < "$WORK/untracked-all.txt"

esc() {
	printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'
}

OUTDIR="$PROJECT/$FOLDER/review"
mkdir -p "$OUTDIR"
TMPPAGE=$(mktemp "$OUTDIR/.review-XXXXXX")

{
	printf '<!doctype html>\n<html lang="en">\n<head>\n'
	printf '<meta charset="utf-8">\n'
	printf '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
	printf '<title>Review of %s</title>\n' "$(esc "$TASK")"
	printf '<style>\n'
	cat "$CLAUDE_DIR/skills/baozi-html-page/assets/page.css"
	printf '</style>\n</head>\n'
	awk -f "$CLAUDE_DIR/scripts/review-html.awk" \
		-v pfile="$WORK/parsed.txt" -v ufile="$WORK/untracked.txt" \
		-v task="$TASK" -v base="$(printf '%s' "$BASE" | cut -c1-12)" \
		"$WORK/parsed.txt" "$WORK/untracked.txt" "$WORK/diff.txt"
	printf '<footer>Written by review-html.sh from <code>knowledge-base/tasks/%s/review.md</code> and the diff from %s (<code>%s</code>) on %s. Tick findings in review.md and run the script again. Do not edit this page.</footer>\n' \
		"$(esc "$TASK")" "$(esc "$BASEREF")" "$(printf '%s' "$BASE" | cut -c1-12)" "$(date '+%Y-%m-%d %H:%M')"
	printf '</div>\n</body>\n</html>\n'
} > "$TMPPAGE"

chmod 644 "$TMPPAGE"
mv "$TMPPAGE" "$OUTDIR/$TASK.html"
TMPPAGE=""

printf '%s/review/%s.html\n' "$FOLDER" "$TASK"
