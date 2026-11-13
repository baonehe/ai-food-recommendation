FNR == 1 { file++; inside = 0 }
/^#+[[:space:]]/ { inside = ($0 ~ /^##[[:space:]]+Breakdown[[:space:]]*$/); next }
!inside { next }
{
	line = $0
	if (!sub(/^([-*+]|[0-9]+[.)])[ \t]+/, "", line)) next
	box = ""
	if (match(line, /^\[.\][ \t]*/)) { box = substr(line, 2, 1); line = substr(line, RLENGTH + 1) }
	gsub(/^[ \t]+|[ \t]+$/, "", line)
	ticked = (box == "x" || box == "X")
}
part == "open" { if (box != "" && !ticked) print $0; next }
part != "done" { next }
file == 1 { if (line != "") want[line] = 1; next }
box == "" { next }
ticked { nticked++; have[line] = 1; next }
{ nopen++; have[line] = 1 }
END {
	if (part != "done") exit 0
	for (item in want) if (!(item in have)) exit 1
	exit !(nticked > 0 && nopen == 0)
}
