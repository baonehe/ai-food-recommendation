#!/bin/sh
set -eu

[ $# -eq 1 ] || { echo "usage: audience-check.sh <claude-dir>" >&2; exit 2; }
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
CLAUDE_DIR=$(CDPATH= cd -- "$1" && pwd)

fail=0
violation() { printf '✗ %s\n' "$1" >&2; fail=3; }

is_exception() {
	case "$1" in
	quick.yml)                 return 0 ;;
	flow.yml)                  return 0 ;;
	parallel.yml)              return 0 ;;  # per-project config, deliberately not MANIFEST-owned
	plane.yml)                 return 0 ;;  # older per-project Plane settings, now plane-* keys of switches.yml, likewise
	backlog.yml)               return 0 ;;
	pages.yml)                 return 0 ;;  # older per-project HTML pages folder, now pages-dir in switches.yml, likewise
	autonomy.yml)              return 0 ;;  # per-project choice copied from templates/autonomy.yml, likewise
	switches.yml)              return 0 ;;  # per-project copy of templates/switches.yml, likewise
	agents/orca-tabs.yml)      return 0 ;;
	settings.local.json)       return 0 ;;  # the project's own permissions, never the tool's
	scheduled_tasks.lock)      return 0 ;;  # runtime lock written by the harness, not a file of ours
	.baozi-files|.baoos-files) return 0 ;;  # install record install.sh writes, absent from the source tree
	.baozi-sums|.baoos-sums)   return 0 ;;  # checksums of that record, written beside it
	.baozi-commit)             return 0 ;;
	shipped-history)           return 0 ;;  # derived list install.sh reads from the source tree, never installed
	esac
	return 1
}

files=$(cd "$CLAUDE_DIR" && find . -type f | sed 's|^\./||' | sort)

for f in $files; do
	is_exception "$f" && continue
	case "$f" in
	CLAUDE.md|rules/*|commands/*.md|agents/*.md|playbooks/*|references/*|skills/*) ;;
	*) continue ;;
	esac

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

[ "$fail" -eq 0 ] || exit 3
echo "✓ every checked .claude/ reference exists"
