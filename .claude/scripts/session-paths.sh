#!/bin/sh
set -eu

usage() {
	echo "usage: session-paths.sh add <project-dir> <path> <task-name|-> [<session-id>]" >&2
	echo "       session-paths.sh outside <project-dir> <task-name>" >&2
	exit 2
}

case "${1:-}" in
add) [ $# -eq 4 ] || [ $# -eq 5 ] || usage ;;
outside) [ $# -eq 3 ] || usage ;;
*) usage ;;
esac
PROJECT=$(CDPATH= cd -- "$2" && pwd)

if [ "$1" = add ]; then
	path=$3
	owner=$4
	session=${5:--}
	case "$path$owner$session" in *'	'* | *'
'*) exit 0 ;; esac
	GITDIR=$(git -C "$PROJECT" rev-parse --absolute-git-dir 2>/dev/null) || exit 0
	REC="$GITDIR/baozi/written-paths.tsv"
	if [ -f "$REC" ] && awk -F'\t' -v p="$path" -v o="$owner" '$1 == p && $3 == o { found = 1; exit } END { exit !found }' "$REC"; then
		exit 0
	fi
	mkdir -p "$GITDIR/baozi"
	printf '%s\t%s\t%s\n' "$path" "$session" "$owner" >> "$REC"
	exit 0
fi

TASK=$3
REC=''
if GITDIR=$(git -C "$PROJECT" rev-parse --absolute-git-dir 2>/dev/null); then
	REC="$GITDIR/baozi/written-paths.tsv"
fi
if [ -z "$REC" ] || [ ! -f "$REC" ]; then
	cat > /dev/null
	exit 0
fi
untracked=$(cd "$PROJECT" && git -c core.quotePath=false ls-files --others --exclude-standard) || untracked=''
foreign=$(awk -F'\t' -v t="$TASK" '
	$3 == "-" { f[$1] = 1 }
	$3 == t { own[$1] = 1 }
	END { for (p in f) if (!(p in own)) print p }
' "$REC")
[ -n "$foreign" ] || { cat > /dev/null; exit 0; }
while IFS= read -r path; do
	[ -n "$path" ] || continue
	printf '%s\n' "$foreign" | grep -Fxq -- "$path" || continue
	printf '%s\n' "$untracked" | grep -Fxq -- "$path" || continue
	printf '%s\n' "$path"
done
exit 0
