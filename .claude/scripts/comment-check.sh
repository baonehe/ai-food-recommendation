#!/bin/sh
set -eu

LIST=0
[ "${1:-}" = --list ] && { LIST=1; shift; }
[ $# -ge 1 ] && [ $# -le 2 ] || { echo "usage: comment-check.sh [--list] <project-dir> [<task-name>]" >&2; exit 2; }

CLAUDE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)
tab=$(printf '\t')

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

base=$(sh "$CLAUDE_DIR/scripts/base-ref.sh" "$@" 2>"$TMP/err") || { cat "$TMP/err" >&2; exit 3; }
base=${base%%"$tab"*}

cd "$PROJECT"
{
	git diff --name-only --no-renames --diff-filter=AM "$base" --
	git ls-files --others --exclude-standard
} | sort -u > "$TMP/files"

while IFS= read -r file; do
	[ -f "$file" ] || continue
	case "${file##*.}" in
	sh|bash|zsh) kind=hash; shell=1; py=0 ;;
	py) kind=hash; shell=0; py=1 ;;
	rb|yml|yaml) kind=hash; shell=0; py=0 ;;
	js|jsx|mjs|cjs|ts|tsx|c|h|cc|cpp|hpp|java|go|rs|cs|swift|kt|php) kind=slash; shell=0; py=0 ;;
	sql|lua) kind=dash; shell=0; py=0 ;;
	*) continue ;;
	esac

	if git ls-files --error-unmatch -- "$file" >/dev/null 2>&1; then
		git diff -U0 --no-color --no-ext-diff "$base" -- "$file" |
		awk '/^@@/ {
			split($3, p, ","); start = substr(p[1], 2) + 0
			n = (p[2] == "") ? 1 : p[2] + 0
			for (i = 0; i < n; i++) print start + i
		}' > "$TMP/added"
	else
		echo ALL > "$TMP/added"
	fi

	awk -v kind="$kind" -v shell="$shell" -v py="$py" -v path="$file" -v addedfile="$TMP/added" -v list="$LIST" '
	function flush() {
		if (buf != "") printf "%s:%d: %s\n", path, bufstart, buf
		buf = ""
	}
	function trim(s) {
		sub(/^[ \t]+/, "", s)
		sub(/[ \t]+$/, "", s)
		return s
	}
	function ctext(s) {
		sub(/^(#+|\/\/+|\/\*+|\*+\/?|--)[ \t]*/, "", s)
		sub(/[ \t]*\*\/[ \t]*$/, "", s)
		return s
	}
	function tpos(s,   n, i, j, ch, pc, qs, depth) {
		n = length(s); i = 1; pc = " "; qs = ""; depth = 0
		if (tq != "") {
			j = index(s, tq)
			if (!j) return 0
			i = j + 3; tq = ""; pc = "x"
		}
		for (; i <= n; i++) {
			ch = substr(s, i, 1)
			if (qs != "") {
				if (ch == "\\" && !(qs == q && nobs)) i++
				else if (ch == qs) { qs = ""; pc = "x" }
				continue
			}
			if (ch == "\\") { i++; pc = "x"; continue }
			if (py && (ch == q || ch == dq) && substr(s, i, 3) == ch ch ch) {
				j = index(substr(s, i + 3), ch ch ch)
				if (!j) { tq = ch ch ch; return 0 }
				i += j + 4; pc = "x"
				continue
			}
			if (ch == q || ch == dq || (kind == "slash" && ch == "`")) { qs = ch; pc = ch; continue }
			if (shell && ch == "$" && substr(s, i + 1, 1) == "{") { depth++; i++; pc = "{"; continue }
			if (shell && ch == "}" && depth > 0) { depth--; pc = ch; continue }
			if (depth == 0 && (pc == " " || pc == "\t")) {
				if (kind == "hash" && ch == "#") return i
				if (kind == "slash" && ch == "/" && (substr(s, i + 1, 1) == "/" || substr(s, i + 1, 1) == "*")) return i
				if (kind == "dash" && ch == "-" && substr(s, i + 1, 1) == "-") return i
			}
			pc = ch
		}
		return 0
	}
	function trailing(s) {
		if (list) { printf "%s:%d: %s\n", path, NR, ctext(s); return }
		if (tolower(s) ~ /instead of|rather than/) printf "%s:%d: a comment that names another option\n", path, NR
	}
	function tripleat(s) {
		dtail = ""
		if (!match(s, trre)) return ""
		dtail = substr(s, RSTART + RLENGTH)
		return substr(s, RSTART + RLENGTH - 3, 3)
	}
	function docstr(piece) {
		piece = trim(piece)
		if (piece == "") return
		dbuf = (dbuf == "") ? piece : dbuf " / " piece
	}
	function docflush() {
		if (list && dwant && dbuf != "") printf "%s:%d: %s\n", path, dstart, dbuf
		dbuf = ""; dwant = 0; indoc = 0
	}
	function opener(s,   m) {
		if (s ~ /\(\(/) return ""
		if (!match(s, hdre)) return ""
		if (RSTART > 1 && substr(s, RSTART - 1, 1) == "<") return ""
		m = substr(s, RSTART, RLENGTH)
		striptabs = (substr(m, 3, 1) == "-")
		sub(/^<<-?[ \t]*/, "", m)
		gsub(hdq, "", m)
		return m
	}
	BEGIN {
		q = sprintf("%c", 39)
		dq = sprintf("%c", 34)
		nobs = (shell || kind == "dash")
		trre = "^[rRuUbBfF]?[rRuUbBfF]?(" dq dq dq "|" q q q ")"
		hdre = "<<-?[ \t]*(\\\\?[A-Za-z_][A-Za-z0-9_]*|" q "[^" q "]+" q "|\"[^\"]+\")"
		hdq = "[\\\\" q "\"]"
		while ((getline n < addedfile) > 0) { if (n == "ALL") all = 1; else add[n] = 1 }
	}
	END { flush() }
	heredoc != "" {
		line = $0
		if (striptabs) sub(/^\t+/, "", line)
		if (line == heredoc) heredoc = ""
		flush(); prev = 0; run = 0
		next
	}
	py && tq != "" {
		j = index($0, tq)
		if (indoc) docstr(j ? substr($0, 1, j - 1) : $0)
		pos = tpos($0)
		if (tq == "") docflush()
		if (pos && (all || (NR in add))) trailing(substr($0, pos))
		prev = 0; run = 0
		next
	}
	{
		t = $0
		sub(/^[ \t]+/, "", t)
		c = 0
		if (inblock) { c = 1; if (index(t, "*/")) inblock = 0 }
		else if (kind == "hash" && substr(t, 1, 1) == "#" && substr(t, 1, 2) != "#!") c = 1
		else if (kind == "dash" && substr(t, 1, 2) == "--") c = 1
		else if (kind == "slash") {
			if (substr(t, 1, 2) == "//") c = 1
			else if (substr(t, 1, 2) == "/*") {
				c = 1
				docstart = (substr(t, 1, 3) == "/**")
				if (!index(substr(t, 3), "*/")) inblock = 1
			}
		}
		if (!c) {
			flush(); prev = 0; run = 0
			pos = 0
			if (t != "" && !(kind == "hash" && substr(t, 1, 1) == "#")) {
				if (py) {
					dl = tripleat(t)
					if (dl != "" && (lastcode == "" || lastcode ~ /:$/)) {
						dwant = (code && (all || (NR in add)))
						dstart = NR; dbuf = ""
						j = index(dtail, dl)
						if (j) { docstr(substr(dtail, 1, j - 1)); docflush() }
						else { docstr(dtail); indoc = 1 }
					}
				}
				if (py || shell || all || (NR in add)) pos = tpos($0)
				if (indoc && tq == "") { indoc = 0; dbuf = ""; dwant = 0 }
			}
			if (t != "" && !(NR == 1 && substr(t, 1, 2) == "#!")) code = 1
			cp = pos ? substr($0, 1, pos - 1) : $0
			if (shell) heredoc = opener(cp)
			if (pos && (all || (NR in add))) {
				trailing(substr($0, pos))
				if (kind == "slash" && substr($0, pos, 2) == "/*" && !index(substr($0, pos + 2), "*/")) inblock = 1
			}
			if (trim(cp) != "" && !(NR == 1 && substr(t, 1, 2) == "#!")) lastcode = trim(cp)
			next
		}
		if (!prev) {
			flush()
			blocks++
			exempt = (blocks == 1 && !code)
			run = 0
		}
		if (docstart) { exempt = 1; docstart = 0 }
		prev = 1
		if (exempt || !(all || (NR in add))) { flush(); run = 0; next }
		if (list) {
			text = ctext(t)
			if (buf == "") { buf = text; bufstart = NR } else buf = buf " / " text
			next
		}
		if (run == 0) first = NR
		run++
		if (run == 3) printf "%s:%d: a comment of 3 or more lines\n", path, first
		if (tolower($0) ~ /instead of|rather than/) printf "%s:%d: a comment that names another option\n", path, NR
	}' "$file" >> "$TMP/out"
done < "$TMP/files"

[ -s "$TMP/out" ] || exit 0
sort -t: -k1,1 -k2,2n "$TMP/out"
[ "$LIST" -eq 1 ] && exit 0
exit 1
