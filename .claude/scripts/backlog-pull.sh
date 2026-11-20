#!/bin/sh
set -eu
[ $# -eq 1 ] || { echo 'usage: backlog-pull.sh <project-dir>' >&2; exit 2; }
CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
fail_config() { printf 'backlog-pull.sh: %s\n' "$1" >&2; exit 2; }
lookup() {
	[ -f "$1" ] || return 1
	awk -v key="$2" '
	index($0, key ":") == 1 {
		v = $0
		sub("^[^:]*:[ \t]*", "", v)
		sub(/^#.*$/, "", v)
		sub(/[ \t]+#.*$/, "", v)
		sub(/[ \t]+$/, "", v)
		print v
		found = 1
		exit
	}
	END { exit !found }' "$1"
}
setting() {
	lookup "$PROJECT/.claude/switches.yml" "backlog-$1" \
		|| lookup "$PROJECT/.claude/backlog.yml" "$1" \
		|| lookup "$CLAUDE_DIR/templates/switches.yml" "backlog-$1" \
		|| true
}
kind=$(setting kind)
location=$(setting location)
[ -n "$location" ] || fail_config 'set backlog-kind and backlog-location in .claude/switches.yml'
case "$kind" in
	github|gitlab) ;;
	*) fail_config 'kind must be github or gitlab; WBS waits for a real file and its column format' ;;
esac
printf '%s\n' "$location" | grep -Eq '^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+$' || fail_config 'location must be an owner/repo or group/project path'
case "/$location/" in */../*|*/./*) fail_config 'location cannot contain . or .. path segments' ;; esac
if [ "$kind" = github ]; then
	case "$location" in */*/*) fail_config 'GitHub location must be owner/repo' ;; esac
fi
command -v jq >/dev/null 2>&1 || fail_config 'jq is required'
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM
case "$kind" in
	github)
		(cd "$PROJECT" && gh api "repos/$location/issues?state=open&per_page=100" --paginate) > "$TMP/raw"
		;;
	gitlab)
		encoded=$(jq -nr --arg path "$location" '$path | @uri')
		(cd "$PROJECT" && glab api "projects/$encoded/issues?state=opened&per_page=100" --paginate) > "$TMP/raw"
		;;
esac
if ! jq -sc --arg kind "$kind" '
	flatten | map(
		if $kind == "github" then
			select(.pull_request == null and .state == "open") |
			{id: .number, title, url: .html_url, body: (.body // "")}
		else
			select(.state == "opened") |
			{id: .iid, title, url: .web_url, body: (.description // "")}
		end
	) |
	if all(.[];
		(.id | type == "number" and . > 0 and . == floor) and
		(.title | type == "string") and (.body | type == "string") and
		(.url | type == "string" and test("^https?://[^\\s\\x00-\\x1f\\x7f\\\\]+$")))
	then . else error("invalid issue fields") end
' "$TMP/raw" > "$TMP/issues"; then
	echo 'backlog-pull.sh: invalid issue response; no tasks created' >&2
	exit 1
fi
jq -c '.[]' "$TMP/issues" > "$TMP/rows"
while IFS= read -r issue; do
	url=$(printf '%s\n' "$issue" | jq -r '.url')
	found=0
	for requirement in "$PROJECT"/knowledge-base/tasks/*/requirement.md; do
		[ -f "$requirement" ] || continue
		if grep -Fxq "Source: $url" "$requirement"; then
			found=1
			break
		fi
	done
	[ "$found" -eq 0 ] || continue
	id=$(printf '%s\n' "$issue" | jq -r '.id')
	key=$(printf '%s' "$url" | cksum | awk '{ print $1 }')
	printf '%s\n' "$issue" | jq -r '.title, "", .body' | sed 's/^/> /' > "$TMP/request"
	rel=$(sh "$CLAUDE_DIR/scripts/task-new.sh" "$PROJECT" "$kind-$id-$key")
	dir="$PROJECT/knowledge-base/$rel"
	awk -v source="$url" -v request="$TMP/request" '
		NR == 5 { print ""; print "Source: " source }
		{ print }
		/^## What the client asked for$/ {
			print ""
			while ((getline line < request) > 0) print line
			close(request)
			print ""
		}
	' "$dir/requirement.md" > "$TMP/requirement"
	mv "$TMP/requirement" "$dir/requirement.md"
	basename "$dir"
done < "$TMP/rows"
