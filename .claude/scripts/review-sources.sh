#!/bin/sh
set -u

usage() {
	echo "usage: review-sources.sh <project-dir> <task-name>" >&2
	echo "Prints 'light' or 'wide', a tab, and the reason, then the review sources /baozi-review runs, space-separated." >&2
	exit 2
}

[ $# -eq 2 ] || usage
case "$2" in '' | */* | .*) usage ;; esac

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd) || { echo "✗ cannot enter $1" >&2; exit 2; }
TASK_DIR="$PROJECT/knowledge-base/tasks/$2"
[ -d "$TASK_DIR" ] || { echo "✗ no task folder: knowledge-base/tasks/$2" >&2; exit 1; }

section() {
	[ -f "$1" ] || return 0
	awk -v html_comment_filter=1 -f "$SCRIPTS/html-comment.awk" "$1" | awk -v want="## $2" '
		/^## / { on = ($0 == want); next }
		on && NF { print }
	'
}

reasons=''
add() {
	reasons="${reasons:+$reasons; }$1"
}

areas=$(sh "$SCRIPTS/risk-areas.sh" "$PROJECT" "$2" 2>/dev/null)
rc=$?
case $rc in
0) ;;
3) add "unknown scope: no base to diff against" ;;
*) add "unknown scope: risk-areas.sh exited $rc" ;;
esac
case " $(printf '%s ' $areas)" in *" api "*) add "api: a route, handler, or controller changed" ;; esac
case " $(printf '%s ' $areas)" in *" data "*) add "data: a model, repository, migration, or SQL changed" ;; esac

PLAN="$TASK_DIR/plan.md"
if [ ! -f "$PLAN" ]; then
	add "no plan.md"
else
	rollback=$(section "$PLAN" Rollback)
	if [ -z "$rollback" ]; then
		add "the plan records no rollback"
	else
		word=$(printf '%s\n' "$rollback" | grep -ioE 'flag|toggle|migrat[a-z]*|backfill|restore|roll ?out|staged|canary' | head -n 1)
		[ -z "$word" ] || add "the rollback goes through more than a revert: $word"
	fi
	[ -z "$(section "$PLAN" Rollout)" ] || add "the plan has a Rollout section"
fi

if [ -n "$reasons" ]; then
	printf 'wide\t%s\n' "$reasons"
	echo "code-review security-review spec standards"
	exit 0
fi

list="code-review"
case " $(printf '%s ' $areas)" in *" security "*) list="$list security-review" ;; esac
if section "$TASK_DIR/requirement.md" "Acceptance criteria" | grep -qE '^[[:space:]]*-[[:space:]]+\[[ xX]\][[:space:]]*[^[:space:]]'; then
	list="$list spec"
fi
for page in CONVENTIONS.md ARCHITECTURE.md; do
	f="$PROJECT/knowledge-base/$page"
	if [ -f "$f" ] && ! grep -q 'kb:unfilled' "$f"; then
		list="$list standards"
		break
	fi
done
printf 'light\t%s\n' "isolated change with a plain revert"
echo "$list"
