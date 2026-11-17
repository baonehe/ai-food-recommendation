#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
usage: quick-config.sh [--source] <project-dir> <key>

Prints one quick-lane setting, or with --source the file that set it.
Reads <project-dir>/.claude/switches.yml first, then .claude/quick.yml, then .claude/templates/switches.yml, key by key. An explicit empty value stays empty.
Only flat "key: value" lines are read, and a "#" after a space starts a comment.

max-files is a nonnegative integer, or empty for no file limit.
sensitive-domains is a space-separated list of areas in risk-areas.tsv, or empty for none.
An old review domain in the list, such as performance, is dropped with a warning.

Exit 0 on success, 1 for an unknown key or a refused value, 2 on a bad argument.
EOF
}

case "${1:-}" in
	--help)
		usage
		exit 0
		;;
esac

PRINT_SOURCE=0
if [ "${1:-}" = --source ]; then PRINT_SOURCE=1; shift; fi

if [ $# -ne 2 ]; then
	usage >&2
	exit 2
fi

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if ! PROJECT=$(CDPATH= cd -- "$1" 2>/dev/null && pwd); then
	echo "quick-config.sh: no such project folder: $1" >&2
	usage >&2
	exit 2
fi
KEY=$2

lookup() {
	[ -f "$1" ] || return 1
	awk -v key="$KEY" '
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
		END { exit !found }
	' "$1"
}

if value=$(lookup "$PROJECT/.claude/switches.yml"); then
	SOURCE=.claude/switches.yml
elif value=$(lookup "$PROJECT/.claude/quick.yml"); then
	SOURCE=.claude/quick.yml
elif value=$(lookup "$CLAUDE_DIR/templates/switches.yml"); then
	SOURCE=.claude/templates/switches.yml
else
	echo "quick-config.sh: no setting named '$KEY' in .claude/switches.yml or the template" >&2
	exit 1
fi

case "$KEY" in
max-files)
	case "$value" in
	*[!0-9]*) echo "quick-config.sh: max-files must be a nonnegative integer or empty in $SOURCE: $value" >&2; exit 1 ;;
	esac
	;;
sensitive-domains)
	set -f
	kept=""
	for domain in $value; do
		case "$domain" in
		*[!a-z-]*) echo "quick-config.sh: invalid sensitive domain in $SOURCE: $domain" >&2; exit 1 ;;
		esac
		if cut -f1 "$CLAUDE_DIR/scripts/risk-areas.tsv" | grep -qxF -- "$domain"; then
			kept="${kept:+$kept }$domain"
			continue
		fi
		case "$domain" in
		correctness|performance|scripts|design|convention|comments|requirement|agent-config)
			echo "quick-config.sh: $domain in $SOURCE is an old review domain, not a risk area, so the quick lane ignores it. Remove it from sensitive-domains." >&2
			;;
		*) echo "quick-config.sh: unknown sensitive domain in $SOURCE: $domain" >&2; exit 1 ;;
		esac
	done
	set +f
	value=$kept
	;;
*) echo "quick-config.sh: unknown setting: $KEY" >&2; exit 1 ;;
esac

if [ "$PRINT_SOURCE" = 1 ]; then
	printf '%s\n' "$SOURCE"
else
	printf '%s\n' "$value"
fi
