#!/bin/sh
set -eu

usage() {
	echo "usage: upgrade.sh --source <baoos-checkout> | upgrade.sh <project-dir> [--check|--unverified]" >&2
	exit 2
}

refuse() {
	echo "✗ Refused: $1" >&2
	echo "Nothing was changed." >&2
	exit 1
}

is_checkout() {
	[ -f "$1/install.sh" ] && [ -f "$1/VERSION" ] && [ -f "$1/.claude/MANIFEST" ]
}

[ -n "${BAOOS_HOME:-}" ] || [ -n "${HOME:-}" ] \
	|| refuse "neither \$BAOOS_HOME nor \$HOME is set, so there is no developer layer to read"
DEV_HOME=${BAOOS_HOME:-$HOME/.baoos}

[ $# -ge 1 ] || usage

if [ "$1" = --source ]; then
	[ $# -eq 2 ] || usage
	[ -d "$2" ] || refuse "not a directory: $2"
	SRC=$(CDPATH= cd -- "$2" && pwd)
	is_checkout "$SRC" || refuse "$SRC is not a baoOS checkout. It has no install.sh, VERSION, or .claude/MANIFEST"
	mkdir -p "$DEV_HOME"
	# The path is one machine's, and a project may commit .claude/, so it lives in the
	# developer layer.
	printf '%s\n' "$SRC" > "$DEV_HOME/source"
	echo "✓ baoOS checkout recorded: $SRC"
	exit 0
fi

case "$1" in -*) usage ;; esac
[ -d "$1" ] || { echo "✗ not a directory: $1" >&2; exit 2; }
PROJECT=$(CDPATH= cd -- "$1" && pwd)
MODE=upgrade
UNVERIFIED=0
if [ $# -eq 2 ]; then
	case "$2" in
	--check) MODE=check ;;
	--unverified) UNVERIFIED=1 ;;
	*) usage ;;
	esac
elif [ $# -gt 2 ]; then
	usage
fi

DEST="$PROJECT/.claude"
RECORD="$DEST/.baoos-files"
SUMS="$DEST/.baoos-sums"
[ -f "$DEST/VERSION" ] || refuse "baoOS is not installed in $PROJECT. Run install.sh from the checkout first"

if [ -n "${BAOOS_SOURCE:-}" ]; then
	SRC=$BAOOS_SOURCE
	from="\$BAOOS_SOURCE"
elif [ -f "$DEV_HOME/source" ]; then
	SRC=$(cat "$DEV_HOME/source")
	from="$DEV_HOME/source"
else
	echo "✗ Refused: no baoOS checkout is recorded." >&2
	echo >&2
	echo "Record it once, then retry:" >&2
	echo "  sh .claude/scripts/upgrade.sh --source <path to the baoOS checkout>" >&2
	echo >&2
	echo "Nothing was changed." >&2
	exit 1
fi
is_checkout "$SRC" || refuse "$SRC, from $from, is not a baoOS checkout"

# Paths in baoOS's own tree hold no space or glob character, so loops over
# $SHIPPED split on words. The project's own files may, so loops over them read lines.
set -f
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# Only the checkout's last commit is installed, so a change that exists only on
# the developer's machine, such as a skip-worktree file, stays there.
TREE=$SRC
git_info=''
top=$(git -C "$SRC" rev-parse --show-toplevel 2>/dev/null || true)
if [ -n "$top" ] && [ "$(CDPATH= cd -P -- "$top" && pwd)" = "$(CDPATH= cd -P -- "$SRC" && pwd)" ]; then
	TREE="$WORK/tree"
	mkdir -p "$TREE"
	git -C "$SRC" archive HEAD | tar -x -C "$TREE"
	is_checkout "$TREE" || refuse "the last commit in $SRC is not a baoOS checkout"
	git_info=" ($(git -C "$SRC" rev-parse --abbrev-ref HEAD) @ $(git -C "$SRC" rev-parse --short HEAD)"
	if [ -n "$(git -C "$SRC" status --porcelain -- .claude install.sh VERSION)" ] \
		|| git -C "$SRC" ls-files -v -- .claude install.sh VERSION | grep -q '^S'; then
		git_info="$git_info, uncommitted changes not installed"
	fi
	git_info="$git_info)"
fi

shipped() {
	while IFS= read -r entry; do
		case "$entry" in ''|'#'*) continue ;; esac
		[ -e "$TREE/.claude/$entry" ] || continue
		(cd "$TREE/.claude" && find "$entry" ! -type d)
	done < "$TREE/.claude/MANIFEST" | LC_ALL=C sort -u
}

own() {
	while IFS= read -r entry; do
		case "$entry" in ''|'#'*) continue ;; esac
		[ -e "$DEST/$entry" ] || [ -L "$DEST/$entry" ] || continue
		(cd "$DEST" && find "$entry" ! -type d) | while IFS= read -r f; do
			grep -qxF -- "$f" "$RECORD" || printf '%s\n' "$f"
		done
	done < "$TREE/.claude/MANIFEST" | LC_ALL=C sort -u
}

# .baoos-sums holds each file's checksum as installed, which tells an edit in the
# project from a change in baoOS.
edited() {
	[ -f "$SUMS" ] && [ -f "$RECORD" ] || return 0
	while IFS= read -r line; do
		f=${line#* }
		f=${f#* }
		grep -qxF -- "$f" "$RECORD" || continue
		[ -f "$DEST/$f" ] || continue
		[ "$(cd "$DEST" && cksum -- "$f")" = "$line" ] || printf '%s\n' "$f"
	done < "$SUMS"
}

in_record() {
	[ ! -f "$RECORD" ] || grep -qxF -- "$1" "$RECORD"
}

SHIPPED=$(shipped)
printf '%s\n' "$SHIPPED" > "$WORK/shipped"
EDITED=$(edited)
printf '%s\n' "$EDITED" > "$WORK/edited"

if [ "$MODE" = check ]; then
	new='' changed='' removed=''
	for f in $SHIPPED; do
		if [ ! -e "$DEST/$f" ] && [ ! -L "$DEST/$f" ]; then
			new="$new$f
"
		elif in_record "$f" && ! grep -qxF -- "$f" "$WORK/edited" \
			&& ! cmp -s "$TREE/.claude/$f" "$DEST/$f"; then
			changed="$changed$f
"
		fi
	done
	if [ -f "$RECORD" ]; then
		while IFS= read -r f; do
			case "$f" in VERSION|.baoos-files|.baoos-sums) continue ;; esac
			grep -qxF -- "$f" "$WORK/shipped" && continue
			[ -e "$DEST/$f" ] && removed="$removed$f
"
		done < "$RECORD"
	fi
	count() { printf '%s' "$1" | grep -c . || true; }

	echo "Installed: $(cat "$DEST/VERSION")"
	echo "Source:    $(cat "$TREE/VERSION") · $SRC$git_info"
	if [ -f "$RECORD" ] && [ ! -f "$SUMS" ]; then
		echo "No checksums: the last install recorded none, so a file edited here"
		echo "           cannot be told from one baoOS changed. Any ~ line may be either."
	fi
	if [ -n "$EDITED" ]; then
		echo "Edited here: $(count "$EDITED") file(s) baoOS ships. An upgrade stops until each edit moves out."
		printf '%s\n' "$EDITED" | sed 's/^/  ! /'
	fi

	if [ "$(cat "$DEST/VERSION")" = "$(cat "$TREE/VERSION")" ] \
		&& [ -z "$new$changed$removed" ]; then
		echo "Up to date."
		exit 0
	fi
	echo "Files:     $(count "$changed") changed, $(count "$new") new, $(count "$removed") removed"
	printf '%s' "$changed" | sed 's/^/  ~ /'
	printf '%s' "$new" | sed 's/^/  + /'
	printf '%s' "$removed" | sed 's/^/  - /'
	exit 0
fi

# Before the install record existed, only install.sh can tell the project's
# own files apart, so it decides, and refuses where it must.
if [ ! -f "$RECORD" ]; then
	BAOOS_UPGRADE=1
	export BAOOS_UPGRADE
	exec sh "$TREE/install.sh" "$PROJECT"
fi

if [ ! -f "$SUMS" ] && [ "$UNVERIFIED" -eq 0 ]; then
	echo "✗ Refused: the last install recorded no checksums." >&2
	echo >&2
	echo "Without them, a file edited here cannot be told from one baoOS changed," >&2
	echo "and the upgrade would overwrite the edit. Run --check, make sure no ~ line" >&2
	echo "is an edit of your own, then retry with:" >&2
	echo "  sh .claude/scripts/upgrade.sh . --unverified" >&2
	echo >&2
	echo "This upgrade records them, so it is needed once." >&2
	echo "Nothing was changed." >&2
	exit 1
fi

if [ -n "$EDITED" ]; then
	echo "✗ Refused: the project edited files baoOS ships, and an upgrade replaces them." >&2
	echo >&2
	printf '%s\n' "$EDITED" | sed 's|^|  .claude/|' >&2
	echo >&2
	echo "Move each edit where an upgrade keeps it, then undo it in the file:" >&2
	echo "  a project fact or rule      knowledge-base/" >&2
	echo "  a permission or hook        .claude/settings.local.json" >&2
	echo "  a command, skill, or agent  a new file of the project's own beside it" >&2
	echo "A change baoOS itself needs is feedback for its maintainer, through /b-help." >&2
	echo "Nothing was changed." >&2
	exit 1
fi

OWN=$(own)
clash=$(printf '%s\n' "$OWN" | grep -xF -f "$WORK/shipped" || true)
if [ -n "$clash" ]; then
	echo "✗ Refused: baoOS now ships a file where the project keeps its own." >&2
	echo >&2
	printf '%s\n' "$clash" | sed 's|^|  .claude/|' >&2
	echo >&2
	echo "Rename or move each one, then retry." >&2
	echo "Nothing was changed." >&2
	exit 1
fi

KEEP="$WORK/keep"
printf '%s\n' "$OWN" | while IFS= read -r f; do
	[ -n "$f" ] || continue
	mkdir -p "$KEEP/$(dirname -- "$f")"
	cp -P "$DEST/$f" "$KEEP/$f"
done

# install.sh replaces this script while it runs. The shell keeps reading the
# file it opened, which the replacement only unlinks.
rc=0
BAOOS_UPGRADE=1 sh "$TREE/install.sh" "$PROJECT" --yes || rc=$?

printf '%s\n' "$OWN" | while IFS= read -r f; do
	[ -n "$f" ] || continue
	mkdir -p "$DEST/$(dirname -- "$f")"
	cp -P "$KEEP/$f" "$DEST/$f"
done
if [ -n "$OWN" ]; then
	echo "✓ kept the project's own files:"
	printf '%s\n' "$OWN" | sed 's|^|  .claude/|'
fi
exit "$rc"
