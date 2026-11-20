#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: review-html.sh <project-dir> <task-name>

Writes a task's review as an HTML page at <folder>/review/<task-name>.html,
where <folder> is what pages-config.sh prints for dir. Prints that path.

The page reads, from the task folder, review.md for the findings and
review-brief.md for what the change does, when it exists, plus
test-report.md and the plan's file scope. From git it reads each file
changed since the task's base, which base-ref.sh names, and the files
review-delta.sh --paths lists as changed after the last round. A file
changed after the round turns the verdict to out of date.

A mermaid fence in review-brief.md becomes a drawing when the agentic-mermaid
CLI is installed, and stays as code when it is not.

review.md and review-brief.md stay the owners. The page is derived, so change
them and run this again. Nobody edits the page by hand.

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
SCRIPTS="$CLAUDE_DIR/scripts"
ASSETS="$CLAUDE_DIR/skills/baozi-html-page/assets"
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || bad "no such project folder: $1"
TASKDIR="$PROJECT/knowledge-base/tasks/$TASK"
REVIEW="$TASKDIR/review.md"

if [ ! -f "$REVIEW" ]; then
	echo "review-html.sh: $TASK has no review.md. Run /baozi-review first." >&2
	exit 1
fi

WORK=$(mktemp -d)
TMPPAGE=""
trap 'rm -rf "$WORK"; [ -z "$TMPPAGE" ] || rm -f "$TMPPAGE"' EXIT

awk -f "$SCRIPTS/html-comment.awk" -f "$SCRIPTS/review-parse.awk" "$REVIEW" > "$WORK/parsed.txt"

if grep -q "^BAD$(printf '\t')" "$WORK/parsed.txt"; then
	echo "review-html.sh: review.md has a finding in the wrong form, so no page was written." >&2
	echo "Run sh .claude/scripts/review-gate.sh . $TASK to see each one." >&2
	exit 3
fi

if ! FOLDER=$(sh "$SCRIPTS/pages-config.sh" "$PROJECT" dir); then
	exit 1
fi
while [ "$FOLDER" != "${FOLDER%/}" ]; do FOLDER=${FOLDER%/}; done

if ! BASELINE=$(sh "$SCRIPTS/base-ref.sh" "$PROJECT" "$TASK"); then
	exit 1
fi
BASE=$(printf '%s\n' "$BASELINE" | cut -f1)
BASEREF=$(printf '%s\n' "$BASELINE" | cut -f2)

cd "$PROJECT"

GIT="git -c core.quotepath=false"
if ! $GIT diff --no-color --no-ext-diff --no-renames --numstat --relative "$BASE" -- . ":(exclude)knowledge-base/tasks" ":(exclude)$FOLDER/review" > "$WORK/numstat.txt"; then
	echo "review-html.sh: git diff against $BASE failed" >&2
	exit 1
fi
$GIT ls-files --others --exclude-standard -- . > "$WORK/untracked.txt"
while IFS= read -r f; do
	case "$f" in
		knowledge-base/tasks/* | "$FOLDER"/review/*) continue ;;
	esac
	n=$(wc -l < "$f" | tr -d ' ')
	printf '%s\t0\t%s\n' "$n" "$f" >> "$WORK/numstat.txt"
done < "$WORK/untracked.txt"

BRANCH=$($GIT rev-parse --abbrev-ref HEAD 2>/dev/null || true)
[ "$BRANCH" != "HEAD" ] || BRANCH=""

sh "$SCRIPTS/plan-files.sh" "$PROJECT" "$TASK" > "$WORK/scope.txt" 2>/dev/null || : > "$WORK/scope.txt"

: > "$WORK/after.txt"
: > "$WORK/commits.txt"
MODE=$(sh "$SCRIPTS/review-delta.sh" "$PROJECT" "$TASK" 2>/dev/null | cut -f1) || MODE=""
if [ "$MODE" = "delta" ]; then
	sh "$SCRIPTS/review-delta.sh" "$PROJECT" "$TASK" --paths > "$WORK/after.txt" 2>/dev/null || : > "$WORK/after.txt"
	COMMIT=$(awk -F'\t' '$1 == "COMMIT" { print $2; exit }' "$WORK/parsed.txt")
	if [ -n "$COMMIT" ]; then
		$GIT log --format='%h%x09%ad%x09%s' --date=short "$COMMIT..HEAD" > "$WORK/commits.txt" 2>/dev/null || : > "$WORK/commits.txt"
	fi
fi

: > "$WORK/test.md"
[ ! -f "$TASKDIR/test-report.md" ] || cp "$TASKDIR/test-report.md" "$WORK/test.md"

: > "$WORK/brief.txt"
if [ -f "$TASKDIR/review-brief.md" ]; then
	awk -v html_comment_filter=1 -f "$SCRIPTS/html-comment.awk" "$TASKDIR/review-brief.md" > "$WORK/brief-raw.txt"
	awk -v work="$WORK" '
		!infence && match($0, /^[ \t]*(```+|~~~+)[ \t]*mermaid[ \t]*$/) {
			fence = $0
			sub(/^[ \t]*/, "", fence)
			sub(/[ \t]*mermaid[ \t]*$/, "", fence)
			infence = 1
			n++
			out = work "/d" n ".mmd"
			printf "" > out
			print "\001MERMAID\t" n
			next
		}
		infence {
			t = $0
			sub(/^[ \t]+/, "", t)
			if (index(t, fence) == 1) { infence = 0; close(out); next }
			print > out
			next
		}
		{ print }
	' "$WORK/brief-raw.txt" > "$WORK/brief.txt"
	if ls "$WORK"/d*.mmd >/dev/null 2>&1 && sh "$SCRIPTS/agentic-mermaid-check.sh" >/dev/null 2>&1; then
		for mmd in "$WORK"/d*.mmd; do
			sh "$SCRIPTS/agentic-mermaid-render.sh" "$mmd" "${mmd%.mmd}.svg" >/dev/null 2>&1 || rm -f "${mmd%.mmd}.svg"
		done
	fi
fi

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
	cat "$ASSETS/page.css"
	cat "$ASSETS/review-page.css"
	printf '</style>\n</head>\n'
	awk -f "$SCRIPTS/review-html.awk" \
		-v pfile="$WORK/parsed.txt" -v bfile="$WORK/brief.txt" -v nfile="$WORK/numstat.txt" \
		-v sfile="$WORK/scope.txt" -v afile="$WORK/after.txt" -v cfile="$WORK/commits.txt" \
		-v tfile="$WORK/test.md" -v work="$WORK" -v wordmark="$ASSETS/md-page/wordmark.svg" \
		-v task="$TASK" -v branch="$BRANCH" -v baseref="$BASEREF" \
		"$WORK/parsed.txt" "$WORK/brief.txt" "$WORK/numstat.txt" "$WORK/scope.txt" \
		"$WORK/after.txt" "$WORK/commits.txt" "$WORK/test.md"
	printf '<footer>Written by review-html.sh from <code>knowledge-base/tasks/%s/</code> and git against %s (<code>%s</code>) on %s. Change review.md or review-brief.md and run the script again. Do not edit this page.</footer>\n' \
		"$(esc "$TASK")" "$(esc "$BASEREF")" "$(printf '%s' "$BASE" | cut -c1-12)" "$(date '+%Y-%m-%d %H:%M')"
	printf '</div>\n</body>\n</html>\n'
} > "$TMPPAGE"

chmod 644 "$TMPPAGE"
mv "$TMPPAGE" "$OUTDIR/$TASK.html"
TMPPAGE=""

printf '%s/review/%s.html\n' "$FOLDER" "$TASK"
