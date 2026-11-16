#!/bin/sh
set -eu

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

DOMAIN=""
if [ $# -eq 2 ] && [ "$1" = "--domain" ]; then
	DOMAIN=$2
elif [ $# -ne 0 ]; then
	echo "usage: growth-report.sh [--domain <name>]" >&2
	exit 2
fi

if ! DEV_HOME=$(sh "$CLAUDE_DIR/scripts/growth-home.sh" 2>/dev/null); then
	echo "no lessons recorded yet"
	exit 0
fi

LEDGER="$DEV_HOME/growth/ledger.tsv"
TARGETS="$DEV_HOME/growth/targets.md"

if [ ! -s "$LEDGER" ]; then
	echo "no lessons recorded yet"
	exit 0
fi

new_name() {
	case "$1" in
	security) echo security-review ;;
	requirement) echo spec ;;
	convention|design|comments) echo standards ;;
	correctness|performance|data|api|scripts|accessibility|agent-config) echo code-review ;;
	*) printf '%s\n' "$1" ;;
	esac
}
[ -z "$DOMAIN" ] || DOMAIN=$(new_name "$DOMAIN")

MAPPED=$(mktemp)
trap 'rm -f "$MAPPED"' EXIT HUP INT TERM
awk -F'\t' -v OFS='\t' '
	function map(d) {
		if (d == "security") return "security-review"
		if (d == "requirement") return "spec"
		if (d ~ /^(convention|design|comments)$/) return "standards"
		if (d ~ /^(correctness|performance|data|api|scripts|accessibility|agent-config)$/) return "code-review"
		return d
	}
	{ k = $1 OFS $2 OFS $3 OFS map($4); if (!(k in sum)) order[++n] = k; sum[k] += $5 }
	END { for (i = 1; i <= n; i++) print order[i], sum[order[i]] }
' "$LEDGER" > "$MAPPED"
LEDGER=$MAPPED

last10=$(awk -F'\t' '
	{ key = $1 FS $2; if (!(key in seen)) { seen[key] = 1; print $3 FS $1 FS $2 } }
' "$LEDGER" | sort -r | head -n 10)

keys=$(printf '%s\n' "$last10" | awk -F'\t' '{ print $2 FS $3 }')

if [ -n "$DOMAIN" ]; then
	rows=$(awk -F'\t' -v domain="$DOMAIN" -v keys="$keys" '
		BEGIN {
			n = split(keys, a, "\n")
			for (i = 1; i <= n; i++) allowed[a[i]] = 1
		}
		$4 == domain && (($1 FS $2) in allowed) { printf "  %s\t%s/%s\t%s🔴\n", $3, $1, $2, $5 }
	' "$LEDGER" | sort -r)
	if [ -z "$rows" ]; then
		printf '%s: no occurrences in the last 10 tasks\n' "$DOMAIN"
	else
		printf '%s in the last 10 tasks:\n' "$DOMAIN"
		printf '%s\n' "$rows"
	fi
	exit 0
fi

targets=$(awk '
	/^## Active/ { active = 1; next }
	/^## / { active = 0 }
	active && /^-[ \t]/ { sub(/^-[ \t]*/, ""); print }
' "$TARGETS" 2>/dev/null)

recur=$(awk -F'\t' -v keys="$keys" '
	BEGIN {
		n = split(keys, a, "\n")
		for (i = 1; i <= n; i++) allowed[a[i]] = 1
	}
	(($1 FS $2) in allowed) && $5 + 0 > 0 { count[$4]++ }
	END { for (d in count) printf "%s\t%s\n", d, count[d] }
' "$LEDGER" | sort)

history=$(awk -F'\t' '
	$5 + 0 > 0 {
		if (!(($4 FS $1) in seen)) { seen[$4 FS $1] = 1; projects[$4]++ }
		if ($3 > last[$4]) last[$4] = $3
	}
	END { for (d in last) printf "%s\t%s\t%s\n", d, projects[d], last[d] }
' "$LEDGER")

recur_line=""
if [ -n "$recur" ]; then
	recur_line=$(printf '%s\n' "$recur" | awk -F'\t' -v history="$history" '
		BEGIN {
			n = split(history, h, "\n")
			for (i = 1; i <= n; i++) { split(h[i], f, "\t"); projects[f[1]] = f[2]; last[f[1]] = f[3] }
		}
		{
			label = ($2 + 0 >= 3) ? "target" : "approaching"
			where = (projects[$1] + 0 == 1) ? "1 project" : projects[$1] " projects"
			line = line (line == "" ? "" : ", ") $1 " " $2 "/10 (" label ", " where ", last " last[$1] ")"
		}
		END { print line }
	')
fi

fading=""
last5=$(printf '%s\n' "$last10" | head -n 5 | awk -F'\t' '{ print $2 FS $3 }')
if [ "$(printf '%s\n' "$last5" | grep -c .)" -ge 5 ] && [ -n "$targets" ]; then
	red=$(awk -F'\t' -v keys="$last5" '
		BEGIN { n = split(keys, a, "\n"); for (i = 1; i <= n; i++) allowed[a[i]] = 1 }
		(($1 FS $2) in allowed) && $5 + 0 > 0 { seen[$4] = 1 }
		END { for (d in seen) print d }
	' "$LEDGER")
	fading=$(printf '%s\n' "$targets" | sed -n 's/^(\([a-z0-9_-]*\)).*/\1/p' | while IFS= read -r d; do
		d=$(new_name "$d")
		printf '%s\n' "$red" | grep -qx -- "$d" || printf '%s\n' "$d"
	done | awk '!seen[$0]++')
fi

if [ -n "$targets" ]; then
	echo "Targets:"
	printf '%s\n' "$targets" | while IFS= read -r t; do printf '  - %s\n' "$t"; done
else
	echo "Targets: none"
fi

if [ -n "$recur_line" ]; then
	printf 'Recurring: %s\n' "$recur_line"
else
	echo "Recurring: none"
fi

if [ -n "$fading" ]; then
	printf 'Fading: %s, no 🔴 in the last 5 tasks\n' "$(printf '%s\n' "$fading" | paste -sd, - | sed 's/,/, /g')"
fi

echo "Last 10 tasks:"
printf '%s\n' "$last10" | awk -F'\t' '{ printf "  %s  %s/%s\n", $1, $2, $3 }'
