#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: audience-check.sh <claude-dir>" >&2; exit 2; }
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
CLAUDE_DIR=$(CDPATH= cd -- "$1" && pwd)

fail=0
violation() { printf '✗ %s\n' "$1" >&2; fail=3; }

is_exception() {
	case "$1" in
	parallel.yml)              return 0 ;;  # per-project config, deliberately not MANIFEST-owned
	batch.yml)                 return 0 ;;  # per-project overrides of templates/batch.yml, likewise
	plane.yml)                 return 0 ;;  # per-project overrides of templates/plane.yml, likewise
	backlog.yml)               return 0 ;;
	pages.yml)                 return 0 ;;  # the project's HTML pages folder, copied from templates/pages.yml, likewise
	autonomy.yml)              return 0 ;;  # per-project choice copied from templates/autonomy.yml, likewise
	settings.local.json)       return 0 ;;  # the project's own permissions, never the tool's
	scheduled_tasks.lock)      return 0 ;;  # runtime lock written by the harness, not a file of ours
	.baoos-files)              return 0 ;;  # install record install.sh writes, absent from the source tree
	.baoos-sums)               return 0 ;;  # checksums of that record, written beside it
	shipped-history)           return 0 ;;  # derived list install.sh reads from the source tree, never installed
	esac
	return 1
}

# First match wins, so the registry is claimed as L2 before the skills/** rule
# can claim it as L1.
layer_of() {
	case "$1" in
	CLAUDE.md|rules/*|commands/*.md|agents/*.md|playbooks/*|references/*) echo L1 ;;
	skills/requesting-code-review/review-domains/registry.md) echo L2 ;;
	skills/*)                                                 echo L1 ;;
	scripts/*|guards/*|workflows/*|workflow.yml|MANIFEST|VERSION|settings.json) echo L2 ;;
	templates/*)                                              echo L3 ;;
	docs/*)                                                   echo L4 ;;
	*)                                                        echo '?' ;;
	esac
}

files=$(cd "$CLAUDE_DIR" && find . -type f | sed 's|^\./||' | sort)

for f in $files; do
	is_exception "$f" && continue

	[ "$(layer_of "$f")" = "?" ] && violation \
		"rule 1: $f is in no layer. Classify it in audience-check.sh, or move it into one"

	case "$f" in
	README.md|*/README.md)
		violation "rule 2: $f. No README.md under .claude/; every file here installs into every project" ;;
	esac
done

L4REF='\.claude/docs/|\.claude/README\.md|docs/(commands|agents|scripts|templates|skills)\.md'

for f in $files; do
	is_exception "$f" && continue
	[ "$(layer_of "$f")" = "L1" ] || continue

	if grep -qE "$L4REF" "$CLAUDE_DIR/$f"; then
		violation "rule 3: $f links to the human layer. L1 is loaded into every session, docs/ is for a person"
	fi

	cited=$(awk '{
		s = $0
		while (match(s, /\.claude\/[A-Za-z0-9._\/-]+/)) {
			print substr(s, RSTART, RLENGTH)
			s = substr(s, RSTART + RLENGTH)
		}
	}' "$CLAUDE_DIR/$f" | sed 's|[.,;:]*$||' | sort -u)

	for c in $cited; do
		rel=${c#.claude/}
		# A recorded exception may be absent: a freshly installed project has none of them.
		is_exception "$rel" && continue
		[ -e "$CLAUDE_DIR/$rel" ] || violation \
			"rule 4: $f cites $c, which does not exist"
	done
done

L4PATH='docs/[A-Za-z0-9._-]*\.md'

if [ -f "$CLAUDE_DIR/settings.json" ] && grep -qE "$L4PATH" "$CLAUDE_DIR/settings.json"; then
	violation "rule 5: settings.json names a docs/ page. A hook must never depend on one"
fi

for f in $files; do
	case "$f" in
	scripts/*.sh) ;;
	*) continue ;;
	esac

	if sed '/^[[:space:]]*#/d' "$CLAUDE_DIR/$f" | grep -qE "$L4PATH"; then
		violation "rule 5: $f reads a docs/ page. The human layer must own no fact a script needs"
	fi
done

[ "$fail" -eq 0 ] || exit 3
echo "✓ every path under .claude/ sits in its declared layer"
