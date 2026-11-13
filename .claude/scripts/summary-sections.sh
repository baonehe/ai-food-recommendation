#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: summary-sections.sh <project-dir> <task-name>" >&2; exit 2; }
CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK="$PROJECT/knowledge-base/tasks/$2"

kind=
risk=
high=0
for doc in "$TASK/plan.md" "$TASK/requirement.md" "$TASK/summary.md"; do
	[ -f "$doc" ] || continue
	value=$(awk -v part=field -v name=Kind -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$doc")
	[ -n "$kind" ] || kind=$value
	value=$(awk -v part=field -v name=Risk -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$doc")
	[ -n "$risk" ] || risk=$value
	[ "$value" != high ] || high=1
done

all() {
	printf '%s\n' '## Rollback' '## Merge danger' '## Handover checklist'
}
case "$kind" in
feature|fix|refactor|hotfix|perf|visual-parity|quick|investigation|prototype) ;;
*) all; exit 0 ;;
esac
case "$risk" in
low|medium|high) ;;
*) all; exit 0 ;;
esac
if [ "$high" = 1 ]; then all; exit 0; fi

paths=$(sh "$CLAUDE_DIR/scripts/plan-files.sh" "$PROJECT" "$2" 2>/dev/null) || paths=
actual=$(sh "$CLAUDE_DIR/scripts/diff-scope.sh" "$PROJECT" "$2" 2>/dev/null) || true
paths=$(printf '%s\n%s\n' "$paths" "$actual" | sed '/^$/d' | sort -u)

for mode in plan diff; do
	if [ "$mode" = plan ]; then
		domains=$(BAOZI_HOME=/dev/null sh "$CLAUDE_DIR/scripts/skill-select.sh" --plan "$PROJECT" "$2" 2>/dev/null) || true
	else
		domains=$(BAOZI_HOME=/dev/null sh "$CLAUDE_DIR/scripts/skill-select.sh" "$PROJECT" "$2" 2>/dev/null) || true
	fi
	if printf '%s\n' "$domains" | grep -qxFf "$CLAUDE_DIR/scripts/risky-domains.txt"; then high=1; fi
done
if [ -f "$TASK/review.md" ]; then
	domains=$(awk -v part=field -v name=Skills -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$TASK/review.md" | tr ', ' '\n\n')
	if printf '%s\n' "$domains" | grep -qxFf "$CLAUDE_DIR/scripts/risky-domains.txt"; then high=1; fi
fi

only_docs_tests=0
if [ -n "$paths" ]; then
	only_docs_tests=1
	while IFS= read -r path; do
		lower=$(printf '%s' "$path" | tr '[:upper:]' '[:lower:]')
		if sh "$CLAUDE_DIR/scripts/test-path.sh" "$path"; then continue; fi
		case "$path" in
		docs/*|*.md) continue ;;
		*) only_docs_tests=0 ;;
		esac
		case "$lower" in
		*migration*|config/*|*/config/*|*.config.*|*default*|.claude/templates/*.yml) high=1 ;;
		esac
	done <<EOF
$paths
EOF
fi

if [ "$high" = 1 ] || [ "$risk" = high ]; then all; exit 0; fi
if [ "$only_docs_tests" = 1 ]; then exit 0; fi
case "$kind" in
investigation|prototype|quick) exit 0 ;;
hotfix) all ;;
*)
	printf '%s\n' '## Rollback'
	[ "$risk" != medium ] || printf '%s\n' '## Merge danger'
	;;
esac
exit 0
