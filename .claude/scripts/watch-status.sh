#!/bin/sh
set -eu

usage() {
	cat >&2 <<'EOF'
  watch-status.sh <project-dir>   one tab-separated row per unfinished batch task:
                                  <task> <stage> <kind> <pane> <updated> <running|stalled>
EOF
	exit 2
}

[ $# -eq 1 ] || usage

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STORE="$SCRIPTS/batch-store.sh"
PROJECT=$(CDPATH= cd -- "$1" && pwd)
NOW=${BAOOS_NOW:-$(date '+%F %T')}
LIMIT=$(sh "$SCRIPTS/batch-config.sh" "$PROJECT" stall_minutes)

minutes_between() {
	awk -v a="$1" -v b="$2" '
	function day(d,   y, m, dd, era, yoe, doy) {
		y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0
		if (m <= 2) y--
		era = int(y / 400); yoe = y - era * 400
		doy = int((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + dd - 1
		return era * 146097 + yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
	}
	function mins(t) { return day(t) * 1440 + substr(t, 12, 2) * 60 + substr(t, 15, 2) }
	BEGIN {
		if (a !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] [0-9][0-9]:[0-9][0-9]/) { print -1; exit }
		print mins(b) - mins(a)
	}'
}

for id in $(sh "$STORE" list "$PROJECT"); do
	bdir=$(sh "$STORE" dir "$PROJECT" "$id")
	kind=$(sh "$STORE" get "$bdir" batch kind)
	created=$(sh "$STORE" get "$bdir" batch created)
	for t in $(sh "$STORE" tasks "$bdir"); do
		get() { sh "$STORE" get "$bdir" "$t" "$1"; }
		stage=$(get stage)
		case "$stage" in
		ready | merged | blocked | cancelled) continue ;;
		esac
		[ -z "$(get handed_over)" ] || continue
		updated=$(get updated)
		age=$(minutes_between "${updated:-$created}" "$NOW")
		state=running
		if [ "$age" -lt 0 ] || [ "$age" -ge "${LIMIT:-15}" ]; then
			state=stalled
		fi
		printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$t" "$stage" "${kind:--}" "$(get pane | sed 's/^$/-/')" "${updated:--}" "$state"
	done
done
