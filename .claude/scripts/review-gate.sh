#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: review-gate.sh <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*)
		echo "✗ /baozi-handover cannot run." >&2
		echo >&2
		echo "Task name must not contain '/' or '..': $2" >&2
		exit 2
		;;
esac

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
REVIEW="$PROJECT/knowledge-base/tasks/$2/review.md"

if [ ! -f "$REVIEW" ]; then
	if reason=$(sh "$CLAUDE_DIR/scripts/task-step.sh" "$PROJECT" "$2" review 2>/dev/null); then
		echo "✓ The review step is skipped by the user: $reason"
		exit 0
	fi
	echo "✗ /baozi-handover cannot run." >&2
	echo >&2
	echo "This task has no review.md." >&2
	echo >&2
	echo "Why this is blocked: shipping unreviewed work is how a convention" >&2
	echo "violation reaches the client." >&2
	echo >&2
	echo "  → /baozi-review" >&2
	exit 1
fi

# review-parse.awk prints BAD for a finding in the wrong form, so the gate
# fails closed on it.
parsed=$(awk -f "$CLAUDE_DIR/scripts/html-comment.awk" -f "$CLAUDE_DIR/scripts/review-parse.awk" "$REVIEW")

problems=""
add() {
	problems="$problems  ✗ $1
"
}

printf '%s\n' "$parsed" | grep -qx SKILLS \
	|| add "no Skills header naming the domains the review ran"
domains=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "DOMAIN" { printf " %s", $2 }')

reviewer=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "REVIEWER" { print $2 }')
case "$reviewer" in
'')      add "no Reviewer header naming who reviewed" ;;
*'{{'*)  add "the Reviewer header is still the template placeholder" ;;
none)    [ -z "$domains" ] || add "Reviewer is none, yet the review ran$domains" ;;
esac

bad=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "BAD" {
	line = $0
	sub(/^BAD\t[^\t]*\t/, "", line)
	print "  ✗ malformed finding: " $2 " " line
}')
[ -z "$bad" ] || problems="$problems$bad
"

unlisted=$(printf '%s\n' "$parsed" | awk -F'\t' -v ds=" $domains " '
	$1 == "OK" && index(ds, " " $3 " ") == 0 {
		print "  ✗ (" $3 ") is not in the Skills header: " $2 " " $6
	}')
[ -z "$unlisted" ] || problems="$problems$unlisted
"

repeats=$(printf '%s\n' "$parsed" | awk -F'\t' '
	function key(    loc) {
		loc = $6
		sub(/^\([^)]*\)[ \t]+/, "", loc)
		if (!match(loc, /^[^ \t]+:[0-9]+(-[0-9]+)?/)) return ""
		return $3 "\t" substr(loc, 1, RLENGTH)
	}
	$1 == "OK" && $5 == 1 { rejected[key()] = 1 }
	$1 == "OK" && $4 == 0 && $5 == 0 { open[++n] = key() }
	END {
		for (i = 1; i <= n; i++) if (open[i] in rejected) {
			split(open[i], part, "\t")
			print "  ✗ repeats a finding marked false positive: (" part[1] ") " part[2]
		}
	}')
[ -z "$repeats" ] || problems="$problems$repeats
"

for domain in $domains; do
	case " code-review security-review spec standards " in
	*" $domain "*) ;;
	*) add "not a review domain: $domain. The domains are code-review, security-review, spec, and standards" ;;
	esac
done
case " $domains " in
*" standards "*)
	listed=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "STD"')
	for page in CONVENTIONS.md ARCHITECTURE.md; do
		if [ ! -f "$PROJECT/knowledge-base/$page" ] || grep -q 'kb:unfilled' "$PROJECT/knowledge-base/$page"; then
			case "$listed" in
			*"$page"*) ;;
			*) add "not listed under Standards not recorded: $page" ;;
			esac
		fi
	done
	;;
esac

if [ -n "$problems" ]; then
	echo "✗ /baozi-handover cannot run."
	echo
	echo "review.md is malformed:"
	printf '%s' "$problems"
	echo
	echo "A finding reads \`- [ ] (domain) path:line: finding\`, and one the user"
	echo "rejected ends \`· false positive: <reason>\`. An open finding never repeats the"
	echo "domain and path:line of one marked false positive."
	echo
	echo "Why this is blocked: /baozi-learn counts each 🔴 by its domain, a finding"
	echo "with no file:line cannot be checked, and a review against a standard"
	echo "nobody recorded must say so."
	echo
	echo "  → /baozi-review"
	exit 3
fi

open=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "OK" && $2 == "🔴" && $4 == 0 { print $6 }')

[ -z "$open" ] && exit 0

echo "✗ /baozi-handover cannot run."
echo
printf '%s blocking finding(s) still open:\n' "$(printf '%s\n' "$open" | wc -l | tr -d ' ')"
printf '%s\n' "$open" | while IFS= read -r line; do
	printf '  🔴 %s\n' "$line"
done
echo
echo "Why this is blocked: 🔴 means a recorded standard is violated, behaviour"
echo "is wrong, or there is a vulnerability. 🟡 and 🟢 do not block."
echo
echo "  → /baozi-fix-review"
exit 1
