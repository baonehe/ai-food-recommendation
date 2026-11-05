#!/bin/sh
set -eu

PLAN_MODE=0
if [ "${1:-}" = --plan ]; then PLAN_MODE=1; shift; fi
case "$PLAN_MODE:$#" in
0:1|0:2|1:2) ;;
*) echo "usage: skill-select.sh <project-dir> [<task-name>] | --plan <project-dir> <task-name>" >&2; exit 2 ;;
esac
TASK=${2:-}

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SKILLS="$CLAUDE_DIR/skills/requesting-code-review/review-domains"
REGISTRY="$SKILLS/registry.md"
PROJECT=$(CDPATH= cd -- "$1" && pwd)

# Pass the 3 on, so /b-review stops before it trusts a selection made from
# uncommitted work alone.
scope_rc=0
if [ "$PLAN_MODE" = 1 ]; then
	paths=$(sh "$CLAUDE_DIR/scripts/plan-files.sh" "$PROJECT" "$TASK") || exit $?
else
	paths=$(sh "$CLAUDE_DIR/scripts/diff-scope.sh" "$PROJECT" ${TASK:+"$TASK"}) || scope_rc=$?
fi
case $scope_rc in 0|3) ;; *) exit "$scope_rc" ;; esac

# targets.md is human-authored prose and must not be able to break skill selection.
targeted=""
if DEV_HOME=$(sh "$CLAUDE_DIR/scripts/growth-home.sh" 2>/dev/null); then
	TARGETS="$DEV_HOME/growth/targets.md"
	if [ -f "$TARGETS" ]; then
		targeted=$(awk '
			/^## Active/ { active = 1; next }
			/^## / { active = 0 }
			active && /^-[ \t]*\(/ {
				line = $0
				sub(/^-[ \t]*\(/, "", line)
				sub(/\).*/, "", line)
				print line
			}
		' "$TARGETS")
	fi
fi

# Removed lines count, since deleting a guard is a security change too, and so
# does the function git names in each hunk header.
CHANGED=$(mktemp)
trap 'rm -f "$CHANGED"' EXIT HUP INT TERM
changed_lines() {
	set -- . ':(exclude)knowledge-base'
	while IFS= read -r owned; do
		[ -n "$owned" ] || continue
		set -- "$@" ":(exclude,literal)$owned"
	done <<EOF
$(git -C "$PROJECT" -c core.quotePath=false diff --name-only "${base:-HEAD}" 2>/dev/null \
		| sh "$CLAUDE_DIR/scripts/baoos-paths.sh" --owned "$PROJECT")
EOF
	git -C "$PROJECT" diff --no-color --no-ext-diff -U0 "${base:-HEAD}" -- "$@" 2>/dev/null
}
[ "$PLAN_MODE" = 1 ] || {
	base=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" "$PROJECT" ${TASK:+"$TASK"} 2>/dev/null | cut -f1)
	changed_lines \
		| sed -n -e '/^+++ /d' -e '/^--- /d' -e 's/^@@[^@]*@@//p' -e '/^[-+]/p'
	git -C "$PROJECT" -c core.quotePath=false ls-files -o --exclude-standard \
		-- . ':(exclude)knowledge-base' \
		| sh "$CLAUDE_DIR/scripts/baoos-paths.sh" "$PROJECT" \
		| while IFS= read -r u; do
			grep -Ihs '' -- "$PROJECT/$u" || true
		done
} > "$CHANGED"
changed_match() {
	grep -iqE -- "$1" "$CHANGED"
}

# They add to a domain's built-in triggers and never replace them. The page is
# human-authored and must not be able to break skill selection.
declared=""
CONVENTIONS="$PROJECT/knowledge-base/CONVENTIONS.md"
if [ -f "$CONVENTIONS" ]; then
	declared=$(awk '
		function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
		{
			line = $0
			if (incomment) {
				if ((i = index(line, "-->")) == 0) next
				line = substr(line, i + 3)
				incomment = 0
			}
			while ((i = index(line, "<!--")) > 0) {
				rest = substr(line, i + 4)
				if ((j = index(rest, "-->")) > 0) {
					line = substr(line, 1, i - 1) substr(rest, j + 3)
				} else {
					line = substr(line, 1, i - 1)
					incomment = 1
				}
			}
			line = trim(line)
		}
		line ~ /^## / { on = (line == "## Review triggers"); header = 0; next }
		!on || index(line, "|") == 0 { next }
		{
			# GFM lets a row leave out its outer pipes. Such a row counts
			# once the header row is seen, or when it is the header itself.
			if (line !~ /^\|/) {
				if (!header && tolower(line) !~ /^domain[ \t]*\|/) next
				line = "|" line
			}
			gsub(/\\\|/, "\001", line)
			split(line, c, "|")
			domain = tolower(trim(c[2]))
			paths = trim(c[3])
			content = trim(c[4])
			gsub(/`/, "", domain)
			gsub(/`/, "", paths)
			gsub(/\001/, "|", content)
			if (content ~ /^`.*`$/) content = substr(content, 2, length(content) - 2)
			if (tolower(paths) == "none") paths = ""
			if (tolower(content) == "none") content = ""
			if (domain == "domain") { header = 1; next }
			if (domain == "" || domain ~ /^:?-+:?$/) next
			if (paths != "") print domain "\tpaths\t" paths
			if (content != "") print domain "\tcontent\t" content
		}
	' "$CONVENTIONS")
fi

for f in "$SKILLS"/*.md; do
	[ -f "$f" ] || continue
	[ "$(basename -- "$f")" = "registry.md" ] && continue

	name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -n 1)
	[ -n "$name" ] || continue
	grep -q "| $name " "$REGISTRY" || continue

	triggers=$(sed -n 's/^triggers:[[:space:]]*//p' "$f" | head -n 1)
	mine=$(printf '%s\n' "$declared" | awk -F'\t' -v d="$name" '$1 == d')
	own_paths=$(printf '%s\n' "$mine" | awk -F'\t' '$2 == "paths" { print $3 }')

	selected=0
	if [ "$triggers" = "always" ]; then
		selected=1
	else
		set -f      # a declared path such as *.bash is a word, not a glob
		for t in $triggers $own_paths; do
			case "$paths" in
			*"$t"*) selected=1; break ;;
			esac
		done
		set +f
	fi

	# Each declared ERE is tried on its own, so one the grep cannot parse never
	# disables the built-in one.
	if [ "$selected" -eq 0 ]; then
		content=$(sed -n 's/^content:[[:space:]]*//p' "$f" | head -n 1)
		if [ -n "$content" ] && changed_match "$content"; then
			selected=1
		fi
	fi
	if [ "$selected" -eq 0 ] && [ -n "$mine" ]; then
		while IFS= read -r ere; do
			if [ -n "$ere" ] && changed_match "$ere" 2>/dev/null; then
				selected=1
				break
			fi
		done <<-EOF
		$(printf '%s\n' "$mine" | awk -F'\t' '$2 == "content" { print $3 }')
		EOF
	fi

	if [ "$selected" -eq 0 ] && [ -n "$targeted" ] \
		&& printf '%s\n' "$targeted" | grep -qx "$name"; then
		selected=1
	fi

	[ "$selected" -eq 1 ] && printf '%s\n' "$name"
done | sort -u

exit "$scope_rc"
