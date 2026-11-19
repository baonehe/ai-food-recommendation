#!/bin/sh
# Adapted from hooks/ponytail-map.js in DietrichGebert/ponytail, commit 96608e0 (MIT License, © 2026 DietrichGebert).
set -eu
budget=${BAOZI_CODE_MAP_CHARS:-${BAOOS_CODE_MAP_CHARS:-2000}}
case "$budget" in ''|*[!0-9]*) exit 0 ;; esac
[ "$budget" -gt 0 ] 2>/dev/null || exit 0
cd -- "${1:-.}" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
LC_ALL=C
export LC_ALL
git -c core.quotePath=false ls-files |
awk '
/[^a-zA-Z0-9_.@+$()\[\]\/-]/ { next }
/(^|\/)(node_modules|\.git|dist|build|out|vendor|venv|\.venv|__pycache__|coverage|\.next|target|migrations|versions|fixtures|tests?|__tests__|spec)(\/|$)/ { next }
/(^|\/)(test_[^/]*|[^/]*(_test|\.test|\.spec|\.gen|\.min|\.d)\.[a-z]+)$/ { next }
/\.(py|js|jsx|mjs|cjs|ts|tsx|go|rs|rb|java|kt|php|swift|cs)$/ {
    rank = (tolower($0) ~ /(util|helper|lib|common|shared|service|component|hook|core|model|schema|api)/) ? 0 : 1
    print rank "\t" $0
}' | sort | head -n 500 |
while IFS="$(printf '\t')" read -r rank file; do
    [ -f "$file" ] && [ ! -L "$file" ] || continue
    printf '%s\n' "$file"
done |
awk -v budget="$budget" '
function add(name) {
    sub(/^[ \t]+/, "", name)
    sub(/[ \t]+$/, "", name)
    sub(/^type[ \t]+/, "", name)
    sub(/^.*[ \t]+as[ \t]+/, "", name)
    if (name !~ /^[A-Za-z$][A-Za-z0-9_$]*([.][A-Za-z$][A-Za-z0-9_$]*)?$/ || seen[dir SUBSEP name] || count[dir] >= 30 || perfile >= 3) return
    seen[dir SUBSEP name] = 1
    names[dir] = names[dir] (count[dir]++ ? ", " : "") name
    perfile++
}
function first(text) {
    sub(/[^A-Za-z0-9_$.].*$/, "", text)
    add(text)
}
{
    file = $0
    dir = file
    if (dir !~ /\//) dir = "."
    else sub(/\/[^/]*$/, "", dir)
    if (!(dir in folders)) { folders[dir] = 1; order[++n] = dir }
    ext = file
    sub(/^.*[.]/, "", ext)
    quote = sprintf("%c", 39)
    cmd = "head -c 65536 -- " quote "./" file quote " 2>/dev/null"
    perfile = 0
    while ((cmd | getline line) > 0) {
        text = line
        if (ext == "py" && text ~ /^(async[ \t]+)?def[ \t]+|^class[ \t]+/) {
            sub(/^(async[ \t]+)?(def|class)[ \t]+/, "", text)
            first(text)
        } else if (ext ~ /^(js|jsx|mjs|cjs|ts|tsx)$/ && text ~ /^export[ \t]/) {
            sub(/^export[ \t]+(default[ \t]+)?(async[ \t]+)?/, "", text)
            if (text ~ /^(function\*?|class|const|let|var|interface|type|enum)[ \t]+/) {
                sub(/^[^ \t]+[ \t]+/, "", text)
                first(text)
            } else if (text ~ /^[{]/) {
                sub(/^[{]/, "", text)
                sub(/[}].*$/, "", text)
                parts = split(text, exports, ",")
                for (j = 1; j <= parts; j++) add(exports[j])
            }
        } else if (ext == "go" && text ~ /^(func|type)[ \t]+/) {
            sub(/^(func|type)[ \t]+/, "", text)
            sub(/^\([^)]*\)[ \t]*/, "", text)
            if (text ~ /^[A-Z]/) first(text)
        } else if (ext == "rs" && text ~ /^pub[ \t]+(async[ \t]+)?(fn|struct|enum|trait|type)[ \t]+/) {
            sub(/^pub[ \t]+(async[ \t]+)?[^ \t]+[ \t]+/, "", text)
            first(text)
        } else if (ext == "rb" && text ~ /^[ \t]*(def|class|module)[ \t]+/) {
            sub(/^[ \t]*(def|class|module)[ \t]+/, "", text)
            first(text)
        } else if (ext ~ /^(java|kt|swift|cs|php)$/ && text ~ /^[ \t]*(public[ \t]+)?(static[ \t]+)?(final[ \t]+)?(class|interface|enum|record)[ \t]+/) {
            sub(/^[ \t]*(public[ \t]+)?(static[ \t]+)?(final[ \t]+)?(class|interface|enum|record)[ \t]+/, "", text)
            first(text)
        }
    }
    close(cmd)
}
END {
    header = "Codebase map (reuse existing functions):"
    used = length(header) + 1
    output = ""
    for (i = 1; i <= n; i++) {
        dir = order[i]
        if (!count[dir]) continue
        line = dir "/: " names[dir]
        if (used + length(line) + 1 > budget) continue
        output = output line "\n"
        used += length(line) + 1
    }
    if (output != "") printf "%s\n%s", header, output
}'
