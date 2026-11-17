#!/bin/sh
set -eu

usage() {
	echo "usage: upgrade.sh --source <baozi-checkout> | upgrade.sh <project-dir> [--check|--diff|--impact|--unverified]" >&2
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

[ -n "${BAOZI_HOME:-}${BAOOS_HOME:-}" ] || [ -n "${HOME:-}" ] \
	|| refuse "neither \$BAOZI_HOME nor \$HOME is set, so there is no developer layer to read"

[ $# -ge 1 ] || usage

DEV_HOME=$(sh "$(dirname -- "$0")/growth-home.sh" --path) || refuse "the developer layer cannot be resolved"

if [ "$1" = --source ]; then
	[ $# -eq 2 ] || usage
	[ -d "$2" ] || refuse "not a directory: $2"
	SRC=$(CDPATH= cd -- "$2" && pwd)
	is_checkout "$SRC" || refuse "$SRC is not a Baozi checkout. It has no install.sh, VERSION, or .claude/MANIFEST"
	mkdir -p "$DEV_HOME"
	# The path is one machine's, and a project may commit .claude/, so it lives in the
	# developer layer.
	printf '%s\n' "$SRC" > "$DEV_HOME/source"
	echo "✓ Baozi checkout recorded: $SRC"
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
	--diff) MODE=diff ;;
	--impact) MODE=impact ;;
	--unverified) UNVERIFIED=1 ;;
	*) usage ;;
	esac
elif [ $# -gt 2 ]; then
	usage
fi

DEST="$PROJECT/.claude"
REC=.baozi
[ -f "$DEST/.baozi-files" ] || [ ! -f "$DEST/.baoos-files" ] || REC=.baoos
RECORD="$DEST/$REC-files"
SUMS="$DEST/$REC-sums"
[ -f "$DEST/VERSION" ] || refuse "Baozi is not installed in $PROJECT. Run install.sh from the checkout first"

if [ -n "${BAOZI_SOURCE:-}${BAOOS_SOURCE:-}" ]; then
	SRC=${BAOZI_SOURCE:-${BAOOS_SOURCE:-}}
	from="\$BAOZI_SOURCE or \$BAOOS_SOURCE"
elif [ -f "$DEV_HOME/source" ]; then
	SRC=$(cat "$DEV_HOME/source")
	from="$DEV_HOME/source"
else
	echo "✗ Refused: no Baozi checkout is recorded." >&2
	echo >&2
	echo "Record it once, then retry:" >&2
	echo "  sh .claude/scripts/upgrade.sh --source <path to the Baozi checkout>" >&2
	echo >&2
	echo "Nothing was changed." >&2
	exit 1
fi
is_checkout "$SRC" || refuse "$SRC, from $from, is not a Baozi checkout"

# Paths in Baozi's own tree hold no space or glob character, so loops over
# $SHIPPED split on words. The project's own files may, so loops over them read lines.
set -f
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# Only the checkout's last commit is installed, so a change that exists only on
# the developer's machine, such as a skip-worktree file, stays there.
TREE=$SRC
git_info=''
SRC_COMMIT=''
top=$(git -C "$SRC" rev-parse --show-toplevel 2>/dev/null || true)
if [ -n "$top" ] && [ "$(CDPATH= cd -P -- "$top" && pwd)" = "$(CDPATH= cd -P -- "$SRC" && pwd)" ]; then
	TREE="$WORK/tree"
	mkdir -p "$TREE"
	git -C "$SRC" archive HEAD | tar -x -C "$TREE"
	is_checkout "$TREE" || refuse "the last commit in $SRC is not a Baozi checkout"
	SRC_COMMIT=$(git -C "$SRC" rev-parse HEAD)
	git_info=" ($(git -C "$SRC" rev-parse --abbrev-ref HEAD) @ $(git -C "$SRC" rev-parse --short HEAD)"
	if [ -n "$(git -C "$SRC" status --porcelain -- .claude install install.sh VERSION)" ] \
		|| git -C "$SRC" ls-files -v -- .claude install install.sh VERSION | grep -q '^S'; then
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

# .baozi-sums, or .baoos-sums before 5.0.0, holds each file's checksum as
# installed, which tells an edit in the project from a change in Baozi.
edited() {
	[ -f "$SUMS" ] && [ -f "$RECORD" ] || return 0
	while IFS= read -r line; do
		f=${line#* }
		f=${f#* }
		grep -qxF -- "$f" "$RECORD" || continue
		[ -f "$DEST/$f" ] || continue
		[ "$(cd "$DEST" && cksum -- "$f")" = "$line" ] && continue
		[ ! -f "$TREE/.claude/$f" ] || ! cmp -s "$TREE/.claude/$f" "$DEST/$f" || continue
		printf '%s\n' "$f"
	done < "$SUMS"
}

sum_of() {
	awk -v f="$1" '{ n = $0; sub(/^[0-9]+ [0-9]+ /, "", n); if (n == f) { print $1 " " $2; exit } }' "$SUMS"
}

# For an edited file: gone when Baozi no longer ships it, changed when Baozi's
# copy differs from the one the project installed, same otherwise.
upstream_state() {
	if [ ! -f "$TREE/.claude/$1" ] || ! grep -qxF -- "$1" "$WORK/shipped"; then
		echo gone
	elif [ "$(cksum < "$TREE/.claude/$1" | awk '{ print $1 " " $2 }')" != "$(sum_of "$1")" ]; then
		echo changed
	else
		echo same
	fi
}

note_for() {
	case "$(upstream_state "$1")" in
	gone) printf '  (Baozi no longer ships it, so it becomes the project'"'"'s own)' ;;
	changed) printf '  (Baozi changed it too, so the kept copy lacks that change)' ;;
	esac
}

in_record() {
	[ ! -f "$RECORD" ] || grep -qxF -- "$1" "$RECORD"
}

SHIPPED=$(shipped)
printf '%s\n' "$SHIPPED" > "$WORK/shipped"
EDITED=$(edited)
printf '%s\n' "$EDITED" > "$WORK/edited"

classify() {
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
			case "$f" in VERSION|.baozi-files|.baozi-sums|.baozi-commit|.baoos-files|.baoos-sums) continue ;; esac
			grep -qxF -- "$f" "$WORK/shipped" && continue
			grep -qxF -- "$f" "$WORK/edited" && continue
			[ -e "$DEST/$f" ] && removed="$removed$f
"
		done < "$RECORD"
	fi
	return 0
}

INSTALLED_COMMIT=''
[ ! -f "$DEST/.baozi-commit" ] || INSTALLED_COMMIT=$(cat "$DEST/.baozi-commit")

if [ "$MODE" = diff ]; then
	classify
	echo "Commits since the installed one:"
	if [ -z "$INSTALLED_COMMIT" ]; then
		echo "  No installed commit is recorded, so the commits are unknown. Judge from the diff below."
	elif [ -z "$SRC_COMMIT" ]; then
		echo "  $SRC is not a git checkout, so the commits are unknown. Judge from the diff below."
	elif ! git -C "$SRC" cat-file -e "$INSTALLED_COMMIT^{commit}" 2>/dev/null; then
		echo "  The installed commit $INSTALLED_COMMIT is not in $SRC. Judge from the diff below."
	else
		log=$(git -C "$SRC" log --format='%h %s' "$INSTALLED_COMMIT..$SRC_COMMIT" -- .claude install install.sh VERSION)
		if [ -n "$log" ]; then
			printf '%s\n' "$log" | sed 's/^/  /'
		else
			echo "  None."
		fi
	fi
	for f in $changed; do
		echo
		diff -u -L "installed/$f" -L "source/$f" "$DEST/$f" "$TREE/.claude/$f" || true
	done
	for f in $new; do
		echo
		diff -u -L /dev/null -L "source/$f" /dev/null "$TREE/.claude/$f" || true
	done
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		case "$(upstream_state "$f")" in
		changed)
			echo
			echo "Kept, and Baozi changed it too: $f"
			diff -u -L "kept/$f" -L "source/$f" "$DEST/$f" "$TREE/.claude/$f" || true
			;;
		gone)
			echo
			echo "Kept, and Baozi no longer ships it: $f"
			;;
		esac
	done < "$WORK/edited"
	for f in $removed; do
		echo
		echo "Removed: $f"
	done
	exit 0
fi

if [ "$MODE" = impact ]; then
	classify
	cd "$PROJECT"
	set --
	[ ! -f CLAUDE.md ] || set -- CLAUDE.md
	if [ -d knowledge-base ]; then
		while IFS= read -r f; do
			set -- "$@" "$f"
		done <<EOF
$(find knowledge-base -path knowledge-base/tasks -prune -o -type f -print)
EOF
	fi
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		rel=${f#.claude/}
		grep -qxF -- "$rel" "$WORK/shipped" && continue
		{ [ -f "$RECORD" ] && grep -qxF -- "$rel" "$RECORD"; } && continue
		case "$rel" in VERSION|.baozi-*|.baoos-*) continue ;; esac
		set -- "$@" "$f"
	done <<EOF
$(find .claude -type f)
EOF
	found=0
	for f in $changed $removed; do
		terms=.claude/$f
		case "$f" in
		commands/*.md) n=${f#commands/}; terms="$terms /${n%.md}" ;;
		skills/*/SKILL.md) n=${f#skills/}; terms="$terms /${n%/SKILL.md}" ;;
		agents/*.md) n=${f#agents/}; terms="$terms ${n%.md}" ;;
		esac
		hits=''
		if [ $# -gt 0 ]; then
			for t in $terms; do
				hits="$hits$(grep -nHF -e "$t" -- "$@" 2>/dev/null || true)
"
			done
		fi
		hits=$(printf '%s' "$hits" | grep . | LC_ALL=C sort -u || true)
		[ -n "$hits" ] || continue
		found=1
		if grep -qxF -- "$f" "$WORK/shipped"; then echo "~ $f"; else echo "- $f"; fi
		printf '%s\n' "$hits" | sed 's/^/    /'
	done
	[ "$found" -eq 1 ] || echo "No file of the project's own names a changed or removed file."
	exit 0
fi

if [ "$MODE" = check ]; then
	classify
	count() { printf '%s' "$1" | grep -c . || true; }

	echo "Installed: $(cat "$DEST/VERSION")"
	echo "Source:    $(cat "$TREE/VERSION") · $SRC$git_info"
	if [ -f "$RECORD" ] && [ ! -f "$SUMS" ]; then
		echo "No checksums: the last install recorded none, so a file edited here"
		echo "           cannot be told from one Baozi changed. Any ~ line may be either."
	fi
	if [ -n "$EDITED" ]; then
		echo "Edited here: $(count "$EDITED") file(s) Baozi ships. An upgrade keeps each edit."
		while IFS= read -r f; do
			printf '  ! %s%s\n' "$f" "$(note_for "$f")"
		done < "$WORK/edited"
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
	BAOZI_UPGRADE=1 BAOZI_COMMIT=$SRC_COMMIT
	export BAOZI_UPGRADE BAOZI_COMMIT
	exec sh "$TREE/install.sh" "$PROJECT"
fi

if [ ! -f "$SUMS" ] && [ "$UNVERIFIED" -eq 0 ]; then
	echo "✗ Refused: the last install recorded no checksums." >&2
	echo >&2
	echo "Without them, a file edited here cannot be told from one Baozi changed," >&2
	echo "and the upgrade would overwrite the edit. Run --check, make sure no ~ line" >&2
	echo "is an edit of your own, then retry with:" >&2
	echo "  sh .claude/scripts/upgrade.sh . --unverified" >&2
	echo >&2
	echo "This upgrade records them, so it is needed once." >&2
	echo "Nothing was changed." >&2
	exit 1
fi

OWN=$(own)
clash=$(printf '%s\n' "$OWN" | grep -xF -f "$WORK/shipped" || true)
if [ -n "$clash" ]; then
	echo "✗ Refused: Baozi now ships a file where the project keeps its own." >&2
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

EDITKEEP="$WORK/editkeep"
: > "$WORK/kept-note"
: > "$WORK/kept-base"
while IFS= read -r f; do
	[ -n "$f" ] || continue
	mkdir -p "$EDITKEEP/$(dirname -- "$f")"
	cp -Pp "$DEST/$f" "$EDITKEEP/$f"
	state=$(upstream_state "$f")
	printf '%s\t%s\n' "$f" "$state" >> "$WORK/kept-note"
	[ "$state" = gone ] || printf '%s %s\n' "$(sum_of "$f")" "$f" >> "$WORK/kept-base"
done < "$WORK/edited"

: > "$WORK/old-notes"
[ ! -f "$DEST/CHANGELOG.md" ] || cp "$DEST/CHANGELOG.md" "$WORK/old-notes"

# install.sh replaces this script while it runs. The shell keeps reading the
# file it opened, which the replacement only unlinks.
rc=0
BAOZI_UPGRADE=1 BAOZI_COMMIT=$SRC_COMMIT sh "$TREE/install.sh" "$PROJECT" --yes || rc=$?

printf '%s\n' "$OWN" | while IFS= read -r f; do
	[ -n "$f" ] || continue
	mkdir -p "$DEST/$(dirname -- "$f")"
	cp -P "$KEEP/$f" "$DEST/$f"
done
while IFS= read -r f; do
	[ -n "$f" ] || continue
	mkdir -p "$DEST/$(dirname -- "$f")"
	cp -Pp "$EDITKEEP/$f" "$DEST/$f"
done < "$WORK/edited"
if [ -s "$WORK/kept-base" ] && [ -f "$SUMS" ]; then
	awk -v keep="$WORK/kept-base" '
		function name(l,   n) { n = l; sub(/^[0-9]+ [0-9]+ /, "", n); return n }
		BEGIN { while ((getline l < keep) > 0) base[name(l)] = l }
		{ n = name($0); print (n in base) ? base[n] : $0 }
	' "$SUMS" > "$SUMS.tmp" && mv "$SUMS.tmp" "$SUMS"
fi
if [ -n "$OWN" ]; then
	echo "✓ kept the project's own files:"
	printf '%s\n' "$OWN" | sed 's|^|  .claude/|'
fi
if [ -s "$WORK/kept-note" ]; then
	echo "✓ kept the project's edits to files Baozi ships:"
	while IFS="$(printf '\t')" read -r f state; do
		case "$state" in
		changed) echo "  .claude/$f  (Baozi changed this file too, so the kept copy lacks that change)" ;;
		gone) echo "  .claude/$f  (Baozi no longer ships this file, so it is now the project's own)" ;;
		*) echo "  .claude/$f" ;;
		esac
	done < "$WORK/kept-note"
	echo "  Carry an edit back to Baozi with the diff against the copy it started from:"
	echo "    sh .claude/scripts/edited-diff.sh ."
fi
if [ -f "$DEST/CHANGELOG.md" ]; then
	awk -v old="$WORK/old-notes" '
		BEGIN { while ((getline l < old) > 0) if (l ~ /^## /) seen[l] = 1 }
		/^## / { show = ($0 ~ /^## [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]: /) && !($0 in seen) }
		show {
			if (!head) { print ""; print "Changelog since the installed copy, from .claude/CHANGELOG.md:"; head = 1 }
			print "  " $0
		}
	' "$DEST/CHANGELOG.md"
fi
exit "$rc"
