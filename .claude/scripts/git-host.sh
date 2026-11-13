#!/bin/sh
# A pending, missing, or unreadable result never reads as passed.
set -eu

usage() {
	cat >&2 <<'EOF'
  git-host.sh kind <dir>                      print github or gitlab
  git-host.sh find <dir> <branch>             "<id>\t<url>" of the open MR, exit 1 if none
  git-host.sh create <dir> <branch> <target> <title> <body-file>   the open MR, created only when none exists
  git-host.sh status <dir> <id>               key=value lines
  git-host.sh threads <dir> <id>              open review threads, then general comments by others as "comment <author>: <body>", each line starts with an id and a tab
  git-host.sh rerun <dir> <id>                rerun the failed jobs once
  git-host.sh prs-of <dir> <sha>              "<id>\t<url>\t<title>" of each MR holding the commit, nothing when none
  git-host.sh body <dir> <id>                 the MR description as the provider returned it
  git-host.sh comment <dir> <id> <body-file>  post the file's text as one comment on the MR
EOF
	exit 2
}

[ $# -ge 2 ] || usage
CMD=$1
DIR=$2
shift 2

command -v jq >/dev/null 2>&1 || { echo "✗ jq is not installed; git-host.sh reads provider JSON with it" >&2; exit 1; }
cd "$DIR"

kind() {
	_url=$(git remote get-url origin 2>/dev/null) || { echo "✗ no origin remote in $DIR" >&2; return 1; }
	# An SSH host alias such as github-personal still names its provider,
	# so the host is matched loosely.
	case "$_url" in
	*github*) echo github ;;
	*gitlab*) echo gitlab ;;
	*)
		echo "✗ cannot tell the provider of $_url; the origin host must name github or gitlab" >&2
		return 1
		;;
	esac
}

sum() { cksum | cut -d' ' -f1; }

gh_find() {
	_f=$(gh pr list --head "$1" --state open --json number,url --limit 1 |
		jq -r '.[0] // empty | "\(.number)\t\(.url)"')
	[ -n "$_f" ] || return 1
	printf '%s\n' "$_f"
}

gh_create() {
	# A create that timed out may still have opened the PR, so look first.
	gh_find "$1" && return 0
	gh pr create --head "$1" --base "$2" --title "$3" --body-file "$4" >/dev/null
	gh_find "$1"
}

gh_threads_json() {
	_repo=$(gh api 'repos/{owner}/{repo}' --jq .full_name)
	gh api graphql -F owner="${_repo%%/*}" -F name="${_repo#*/}" -F n="$1" -f query='
query($owner: String!, $name: String!, $n: Int!) {
  viewer { login }
  repository(owner: $owner, name: $name) {
    pullRequest(number: $n) {
      reviewDecision
      comments(last: 100) {
        nodes { id body author { login __typename } }
      }
      reviewThreads(first: 100) {
        nodes { id isResolved comments(last: 1) { nodes { id path line body author { login } } } }
      }
      reviews(last: 50, states: CHANGES_REQUESTED) {
        nodes { id body author { login } }
      }
    }
  }
}'
}

# Only `gh api`: the --json fields of gh pr view and gh pr checks vary across
# releases, and gh 2.4, still Ubuntu 22.04's package, lacks headRefOid.
gh_status() {
	_p=$(gh api "repos/{owner}/{repo}/pulls/$1")
	_sha=$(printf '%s' "$_p" | jq -r .head.sha)
	_runs=$(gh api "repos/{owner}/{repo}/commits/$_sha/check-runs?per_page=100" 2>/dev/null || echo '{}')
	_st=$(gh api "repos/{owner}/{repo}/commits/$_sha/status" 2>/dev/null || echo '{}')
	_t=$(gh_threads_json "$1" 2>/dev/null || echo '{}')
	_decision=$(printf '%s' "$_t" | jq -r '.data.repository.pullRequest.reviewDecision // ""' 2>/dev/null || true)
	printf '%s' "$_p" | jq -r --arg d "$_decision" '
		"state=\(if .merged_at != null then "merged" elif .state == "open" then "open" else "closed" end)",
		"head=\(.head.sha)",
		"target=\(.base.ref)",
		"review=\(if $d == "CHANGES_REQUESTED" then "changes" else "clear" end)",
		"approvals=\(if $d == "REVIEW_REQUIRED" then "missing" else "ok" end)",
		"merge=\(
			if .mergeable == false or .mergeable_state == "dirty" then "conflict"
			elif (.mergeable_state | IN("clean", "has_hooks", "unstable")) then "ok"
			elif .mergeable == null or .mergeable_state == "unknown" then "unknown"
			else "blocked:" + .mergeable_state end)"'
	jq -rn --argjson r "$_runs" --argjson s "$_st" '
		([$r.check_runs[]? | {name,
			v: (if .status != "completed" then "pending"
				elif (.conclusion | IN("success", "neutral", "skipped")) then "pass"
				else "fail" end)}]
		 + [$s.statuses[]? | {name: .context,
			v: (if .state == "success" then "pass" elif .state == "pending" then "pending" else "fail" end)}]) as $c |
		"ci=\(
			if ($c | length) == 0 then "none"
			elif any($c[]; .v == "fail") then "failed"
			elif any($c[]; .v == "pending") then "pending"
			else "passed" end)",
		"failed=\([$c[] | select(.v == "fail") | .name] | join(","))"' 2>/dev/null ||
		printf 'ci=none\nfailed=\n'
	_open=$(printf '%s' "$_t" | jq -r '
		.data.repository.pullRequest as $p |
		([$p.reviewThreads.nodes[]? | select(.isResolved | not) | .id + ":" + (.comments.nodes[-1].id // "")]
		 + (if $p.reviewDecision == "CHANGES_REQUESTED" then [$p.reviews.nodes[]? | .id] else [] end)) | .[]' 2>/dev/null || true)
	if [ -n "$_open" ]; then
		printf 'threads=%s\n' "$(printf '%s\n' "$_open" | sum)"
	else
		echo "threads="
	fi
}

gh_threads() {
	gh_threads_json "$1" | jq -r '
		.data.repository.pullRequest as $p |
		($p.reviewThreads.nodes[]? | select(.isResolved | not) | .id as $id | .comments.nodes[-1] |
			"\($id)\t\(.path):\(.line // "-") \(.author.login): \(.body | gsub("\r"; "") | gsub("\n"; " "))"),
		(if $p.reviewDecision == "CHANGES_REQUESTED"
			then ($p.reviews.nodes[]? | "\(.id)\treview \(.author.login) requested changes: \(.body | gsub("\r"; "") | gsub("\n"; " "))")
			else empty end),
		((.data.viewer.login // "") as $me | $p.comments.nodes[]? |
			select($me != "" and .author.__typename != "Bot" and (.author.login // "ghost") != $me) |
			"\(.id)\tcomment \(.author.login // "ghost"): \(.body | gsub("\r"; "") | gsub("\n"; " "))")'
}

gh_rerun() {
	_sha=$(gh api "repos/{owner}/{repo}/pulls/$1" --jq .head.sha)
	gh api "repos/{owner}/{repo}/actions/runs?head_sha=$_sha&status=failure" --jq '.workflow_runs[].id' |
		while IFS= read -r _id; do
			gh api -X POST "repos/{owner}/{repo}/actions/runs/$_id/rerun-failed-jobs" >/dev/null
		done
}

gh_prs_of() {
	_j=$(gh api "repos/{owner}/{repo}/commits/$1/pulls") || return 1
	printf '%s' "$_j" | jq -r '.[] | "\(.number)\t\(.html_url)\t\(.title)"' || return 1
}

gh_body() {
	_j=$(gh api "repos/{owner}/{repo}/pulls/$1") || return 1
	printf '%s' "$_j" | jq -r '.body // ""' || return 1
}

gh_comment() {
	[ -s "$2" ] || { echo "✗ $2 is missing or empty; a comment needs text" >&2; return 1; }
	gh pr comment "$1" --body-file "$2" >/dev/null
}

gl_find() {
	_f=$(glab api "projects/:id/merge_requests?state=opened&source_branch=$1" |
		jq -r '.[0] // empty | "\(.iid)\t\(.web_url)"')
	[ -n "$_f" ] || return 1
	printf '%s\n' "$_f"
}

gl_create() {
	# A create that timed out may still have opened the MR, so look first.
	gl_find "$1" && return 0
	glab api -X POST "projects/:id/merge_requests" \
		-f "source_branch=$1" -f "target_branch=$2" -f "title=$3" \
		-f "description=$(cat "$4")" >/dev/null
	gl_find "$1"
}

gl_status() {
	_m=$(glab api "projects/:id/merge_requests/$1")
	_a=$(glab api "projects/:id/merge_requests/$1/approvals" 2>/dev/null || echo '{}')
	_d=$(glab api "projects/:id/merge_requests/$1/discussions?per_page=100" 2>/dev/null || echo '[]')
	_pid=$(printf '%s' "$_m" | jq -r '(.head_pipeline // .pipeline // {}).id // empty')
	_failed=""
	if [ -n "$_pid" ]; then
		_failed=$(glab api "projects/:id/pipelines/$_pid/jobs?scope[]=failed&per_page=100" 2>/dev/null |
			jq -r '[.[] | select(.allow_failure | not) | .name] | join(",")' 2>/dev/null || true)
	fi
	printf '%s' "$_m" | jq -r '
		(.head_pipeline // .pipeline // {}).status as $p |
		.detailed_merge_status as $d |
		"state=\(if .state == "opened" then "open" elif .state == "merged" then "merged" else "closed" end)",
		"head=\(.sha)",
		"target=\(.target_branch)",
		"ci=\(
			if $p == null then "none"
			elif $p == "success" or $p == "skipped" then "passed"
			elif $p == "failed" or $p == "canceled" then "failed"
			else "pending" end)",
		"review=\(if $d == "requested_changes" then "changes" else "clear" end)",
		"merge=\(
			if .has_conflicts == true or $d == "conflict" then "conflict"
			elif $d == "mergeable" then "ok"
			elif ($d | IN("checking", "unchecked", "preparing", "approvals_syncing",
				"not_approved", "ci_must_pass", "ci_still_running", "discussions_not_resolved", "requested_changes"))
				then "unknown"
			else "blocked:" + ($d // "unknown") end)"'
	printf 'failed=%s\n' "$_failed"
	printf '%s' "$_a" | jq -r '"approvals=\(if (.approvals_left // 0) > 0 then "missing" else "ok" end)"'
	_open=$(printf '%s' "$_d" | jq -r '
		.[] | select(any(.notes[]; .resolvable and (.resolved | not))) | .id + ":" + (.notes[-1].id | tostring)' 2>/dev/null || true)
	if [ -n "$_open" ]; then
		printf 'threads=%s\n' "$(printf '%s\n' "$_open" | sum)"
	else
		echo "threads="
	fi
}

gl_threads() {
	_me=$(glab api user 2>/dev/null | jq -r '.username // ""' 2>/dev/null) || _me=''
	glab api "projects/:id/merge_requests/$1/discussions?per_page=100" | jq -r --arg me "$_me" '
		(.[] | select(any(.notes[]; .resolvable and (.resolved | not))) | .id as $id | .notes[-1] |
			"\($id)\t\(.position.new_path // "-"):\(.position.new_line // "-") \(.author.username): \(.body | gsub("\r"; "") | gsub("\n"; " "))"),
		(.[] | select(all(.notes[]; (.resolvable | not))) | .id as $id | .notes[0] |
			select($me != "" and (.system | not) and (.author.bot | not) and .author.username != $me) |
			"\($id)\tcomment \(.author.username): \(.body | gsub("\r"; "") | gsub("\n"; " "))")'
}

gl_rerun() {
	_pid=$(glab api "projects/:id/merge_requests/$1" | jq -r '(.head_pipeline // .pipeline // {}).id // empty')
	[ -n "$_pid" ] || { echo "✗ MR !$1 has no pipeline" >&2; return 1; }
	glab api -X POST "projects/:id/pipelines/$_pid/retry" >/dev/null
}

gl_prs_of() {
	_j=$(glab api "projects/:id/repository/commits/$1/merge_requests") || return 1
	printf '%s' "$_j" | jq -r '.[] | "\(.iid)\t\(.web_url)\t\(.title)"' || return 1
}

gl_body() {
	_j=$(glab api "projects/:id/merge_requests/$1") || return 1
	printf '%s' "$_j" | jq -r '.description // ""' || return 1
}

gl_comment() {
	[ -s "$2" ] || { echo "✗ $2 is missing or empty; a comment needs text" >&2; return 1; }
	glab api -X POST "projects/:id/merge_requests/$1/notes" -f "body=$(cat "$2")" >/dev/null
}

case "$CMD" in
kind)
	[ $# -eq 0 ] || usage
	kind
	;;
find | create | status | threads | rerun | prs-of | body | comment)
	case "$CMD:$#" in
	find:1 | status:1 | threads:1 | rerun:1 | prs-of:1 | body:1 | create:4 | comment:2) ;;
	*) usage ;;
	esac
	k=$(kind)
	# A function name cannot hold the dash in prs-of.
	fn=$(printf '%s' "$CMD" | tr - _)
	case "$k" in
	github) "gh_$fn" "$@" ;;
	gitlab) "gl_$fn" "$@" ;;
	esac
	;;
*)
	usage
	;;
esac
