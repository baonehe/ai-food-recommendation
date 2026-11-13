#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
usage: task-doc.sh [--force] [--keep KEY]... [--status "<callout>"] [--n-a "<line>"] <project-dir> <task-name> <template> [KEY=VALUE]...

Copies .claude/templates/task-lifecycle/<template>.md into the task folder and
prints the path it wrote. A *-summary template is written as summary.md.

Each {{KEY}} is filled from a KEY=VALUE argument, or else from the project:
  SLUG         the task name without its date
  DATE         today
  START COMMIT git rev-parse HEAD
  TREE         review-delta.sh --snapshot
  REQUIREMENT  plan-gate.sh --requirement-sum
  KIND RISK    the field in plan.md, else in requirement.md
  ROUND        1, or one more than the Round of the review.md it replaces

--force     replace an existing file
--keep KEY  leave {{KEY}} for a later step
--status    replace the Document Status line, such as "[!QUOTE] Not applicable"
--n-a       keep the H1 and the status callout, then write <!-- task:n-a --> and the line

Exit codes: 0 written · 1 refused: the file exists, the task folder is missing,
or a placeholder is left unfilled · 2 usage
EOF
	exit 2
}

FORCE=0
KEEP=" "
STATUS=""
NA=""
NA_SET=0
while [ $# -gt 0 ]; do
	case "$1" in
	--force) FORCE=1; shift ;;
	--keep) [ $# -ge 2 ] && [ -n "$2" ] || usage; KEEP="$KEEP$2 "; shift 2 ;;
	--status) [ $# -ge 2 ] && [ -n "$2" ] || usage; STATUS=$2; shift 2 ;;
	--n-a) [ $# -ge 2 ] && [ -n "$2" ] || usage; NA=$2; NA_SET=1; shift 2 ;;
	-h | --help) usage ;;
	-*) usage ;;
	*) break ;;
	esac
done
[ $# -ge 3 ] || usage

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK=$2
TEMPLATE=$3
shift 3

case "$TASK" in
'' | */* | *..*) usage ;;
esac
case "$TEMPLATE" in
'' | */* | *..*) usage ;;
esac
SRC="$CLAUDE_DIR/templates/task-lifecycle/$TEMPLATE.md"
[ -f "$SRC" ] || usage

REL="knowledge-base/tasks/$TASK"
DIR="$PROJECT/$REL"
if [ ! -d "$DIR" ]; then
	echo "✗ no task folder: $REL" >&2
	exit 1
fi
case "$TEMPLATE" in
*-summary) OUT=summary.md ;;
*) OUT=$TEMPLATE.md ;;
esac
if [ -f "$DIR/$OUT" ] && [ "$FORCE" -eq 0 ]; then
	echo "✗ $REL/$OUT already exists. Pass --force to replace it." >&2
	exit 1
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
VARS="$WORK/vars"
: > "$VARS"

for pair in "$@"; do
	case "$pair" in
	[A-Z]*=*) ;;
	*) usage ;;
	esac
	printf '%s\t%s\n' "${pair%%=*}" "${pair#*=}" >> "$VARS"
done

given() {
	awk -F'\t' -v k="$1" '$1 == k { found = 1 } END { exit !found }' "$VARS"
}

header_field() {
	for _hf_file in "$DIR/plan.md" "$DIR/requirement.md"; do
		[ -f "$_hf_file" ] || continue
		_hf_value=$(awk -v part=field -v name="$1" -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$_hf_file")
		case "$_hf_value" in
		'' | '{{'*) ;;
		*) printf '%s' "$_hf_value"; return 0 ;;
		esac
	done
	return 1
}

computed() {
	case "$1" in
	SLUG) printf '%s' "$TASK" | sed 's/^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-//' ;;
	DATE) date +%F ;;
	START | COMMIT) git -C "$PROJECT" rev-parse HEAD 2>/dev/null ;;
	TREE) sh "$CLAUDE_DIR/scripts/review-delta.sh" "$PROJECT" "$TASK" --snapshot 2>/dev/null ;;
	REQUIREMENT) sh "$CLAUDE_DIR/scripts/plan-gate.sh" --requirement-sum "$PROJECT" "$TASK" 2>/dev/null ;;
	KIND) header_field Kind ;;
	RISK) header_field Risk ;;
	ROUND)
		if [ -f "$DIR/review.md" ]; then
			_r=$(awk -v part=field -v name=Round -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$DIR/review.md")
			case "$_r" in '' | *[!0-9]*) _r=1 ;; esac
			echo $((_r + 1))
		else
			echo 1
		fi
		;;
	*) return 1 ;;
	esac
}

for key in $(grep -o '{{[A-Z_]*}}' "$SRC" | sed 's/[{}]//g' | sort -u); do
	given "$key" && continue
	case "$KEEP" in *" $key "*) continue ;; esac
	if value=$(computed "$key") && [ -n "$value" ]; then
		printf '%s\t%s\n' "$key" "$value" >> "$VARS"
	fi
done

TD_STATUS=$STATUS TD_NA=$NA TD_NA_SET=$NA_SET awk -F'\t' '
	BEGIN { status = ENVIRON["TD_STATUS"]; na = ENVIRON["TD_NA"]; na_set = ENVIRON["TD_NA_SET"] }
	FNR == NR { key[++n] = "{{" $1 "}}"; val[n] = substr($0, length($1) + 2); next }
	{
		line = $0
		for (i = 1; i <= n; i++) {
			out = ""
			while ((p = index(line, key[i])) > 0) {
				out = out substr(line, 1, p - 1) val[i]
				line = substr(line, p + length(key[i]))
			}
			line = out line
		}
		if (status != "" && !status_done && line ~ /^> \[![A-Za-z]+\]/) {
			line = "> " status
			status_done = 1
		}
		if (na_set == "1") {
			if (in_callout && line !~ /^>/) {
				print ""
				print "<!-- task:n-a -->"
				print na
				exit
			}
			if (line ~ /^>/) in_callout = 1
		}
		print line
	}
' "$VARS" "$SRC" > "$WORK/out"

left=$(grep -o '{{[A-Z_]*}}' "$WORK/out" | sed 's/[{}]//g' | sort -u | while IFS= read -r key; do
	case "$KEEP" in *" $key "*) ;; *) printf '%s ' "$key" ;; esac
done)
if [ -n "$left" ]; then
	echo "✗ $REL/$OUT: no value for ${left% }. Pass KEY=VALUE, or --keep KEY to fill it later." >&2
	exit 1
fi

mv "$WORK/out" "$DIR/$OUT"
case "$OUT" in
requirement.md) STEP=requirement ;;
plan.md) STEP=plan ;;
progress.md) STEP=implement ;;
test-report.md) STEP=test ;;
review.md) STEP=review ;;
summary.md) STEP=ship ;;
*) STEP= ;;
esac
if [ -n "$STEP" ]; then
	WORD=$(awk -v part=status -f "$CLAUDE_DIR/scripts/doc-parse.awk" "$DIR/$OUT" | sed 's/^\[![A-Za-z]*\] //')
	if [ -z "$WORD" ] || ! sh "$CLAUDE_DIR/scripts/task-step.sh" --set "$PROJECT" "$TASK" "$STEP" "$WORD" 2> "$WORK/set.err"; then
		echo "✗ $REL/$OUT is written, but the $STEP status could not be recorded in steps.yml. Run: sh .claude/scripts/task-step.sh --set . $TASK $STEP <status>" >&2
		cat "$WORK/set.err" >&2
		exit 1
	fi
fi
printf '%s\n' "$REL/$OUT"
