function esc(s) {
	gsub(/&/, "\\&amp;", s)
	gsub(/</, "\\&lt;", s)
	gsub(/>/, "\\&gt;", s)
	gsub(/"/, "\\&quot;", s)
	return s
}

function gradeof(sec) { return sec == "🔴" ? "red" : (sec == "🟡" ? "yellow" : "green") }
function clsof(g) { return g == "red" ? "danger" : (g == "yellow" ? "warning" : "success") }
function labelof(g) { return g == "red" ? "Blocking" : (g == "yellow" ? "Should fix" : "Suggestion") }

function describe(i, mode,   t, loc) {
	t = esc(ftext[i])
	if (fstate[i] != "open") t = "<span class=\"done\">" t "</span> <span class=\"meta\">" (fstate[i] == "resolved" ? "Resolved" : "False positive") "</span>"
	loc = ""
	if (mode == 1) loc = " <a href=\"#d" i "\">" esc(floc[i]) "</a>"
	if (mode == 2) loc = " " esc(floc[i])
	return "<span class=\"dot " clsof(fg[i]) "\"></span>" labelof(fg[i]) " <span class=\"tag\">" esc(fdom[i]) "</span>" loc " " t
}

function join(a, b, d) { return a == "" ? b : a d b }

function emit(s) { fbuf[fi] = fbuf[fi] s "\n" }

function note(i) {
	emit("<tr class=\"note " clsof(fg[i]) "\" id=\"d" i "\"><td colspan=\"2\">" describe(i, 0) "</td></tr>")
}

function row(kind, n, text,   list, m, a, j, idx) {
	if (frows[fi] >= filecap || total >= totalcap) {
		omit[fi]++
		if (n != "" && omitfrom[fi] == "") omitfrom[fi] = n
		return
	}
	frows[fi]++
	total++
	if (kind == "hunk" || kind == "del") {
		emit("<tr class=\"" kind "\"><td class=\"ln\"></td><td>" esc(text) "</td></tr>")
		return
	}
	emit("<tr class=\"" kind "\" data-line=\"" n "\"><td class=\"ln\">" n "</td><td>" esc(text) "</td></tr>")
	list = want[fpathv[fi] SUBSEP n]
	if (list == "") return
	m = split(list, a, " ")
	for (j = 1; j <= m; j++) {
		idx = a[j]
		if (placed[idx]) continue
		placed[idx] = 1
		hasf[fi] = 1
		note(idx)
	}
}

function startfile(line,   rest, k) {
	nfiles++
	fi = nfiles
	rest = line
	sub(/^diff --git a\//, "", rest)
	k = index(rest, " b/")
	if (k > 0) rest = substr(rest, k + 3)
	fpathv[fi] = rest
	oldleft = 0
	newleft = 0
}

function starthunk(line,   s, p, o, nn, na, nb) {
	s = line
	sub(/^@@ -/, "", s)
	split(s, p, " ")
	o = p[1]
	nn = p[2]
	sub(/^\+/, "", nn)
	na = split(o, ob, ",")
	oldleft = (na > 1) ? ob[2] + 0 : 1
	nb = split(nn, nb2, ",")
	newln = nb2[1] + 0
	newleft = (nb > 1) ? nb2[2] + 0 : 1
	row("hunk", "", line)
}

function sectionhtml(i,   path, summary, cmd, out) {
	path = fpathv[i]
	out = "<section class=\"file\" data-file=\"" esc(path) "\">\n"
	if (hasf[i]) out = out "<details open>\n"
	else out = out "<details>\n"
	out = out "<summary><code>" esc(path) "</code> <span class=\"meta\">+" (adds[i] + 0) " -" (dels[i] + 0) "</span></summary>\n"
	out = out "<div class=\"diff scroll\"><table>\n"
	out = out fbuf[i]
	if (frows[i] == 0 && omit[i] == 0)
		out = out "<tr class=\"hunk\"><td class=\"ln\"></td><td>No line changes to show: a binary file, a mode change, or a rename.</td></tr>\n"
	if (omit[i] > 0) {
		cmd = (path in untracked) ? "git diff --no-index -- /dev/null " path : "git diff " base " -- " path
		out = out "<tr class=\"truncated\"><td class=\"ln\"></td><td>" omit[i] " more rows are not shown"
		if (omitfrom[i] != "") out = out ", from line " omitfrom[i]
		out = out ". Run <code>" esc(cmd) "</code> to see them.</td></tr>\n"
	}
	out = out "</table></div>\n</details>\n</section>"
	return out
}

BEGIN {
	FS = "\t"
	filecap = 400
	totalcap = 3000
}

FILENAME == pfile {
	kind = $1
	if (kind == "ROUND") round = $2
	else if (kind == "UPDATED") updated = $2
	else if (kind == "REVIEWER") reviewer = $2
	else if (kind == "DOMAIN") skills = join(skills, $2, ", ")
	else if (kind == "STD") {
		s = $0
		sub(/^STD\t/, "", s)
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", s)
		std[++nstd] = s
	} else if (kind == "NCK") {
		s = $0
		sub(/^NCK\t/, "", s)
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", s)
		nck[++nnck] = s
	} else if (kind == "OK") {
		item = $0
		for (k = 0; k < 5; k++) sub(/^[^\t]*\t/, "", item)
		nf++
		fg[nf] = gradeof($2)
		fdom[nf] = $3
		fstate[nf] = ($4 == 1) ? (($5 == 1) ? "false-positive" : "resolved") : "open"
		sub(/^\([^)]*\)[ \t]+/, "", item)
		if (match(item, /^[^ \t]+:[0-9]+(-[0-9]+)?:[ \t]+/)) {
			loc = substr(item, 1, RLENGTH)
			ftext[nf] = substr(item, RLENGTH + 1)
			sub(/:[ \t]+$/, "", loc)
		} else {
			loc = ""
			ftext[nf] = item
		}
		floc[nf] = loc
		path = loc
		sub(/:[0-9]+(-[0-9]+)?$/, "", path)
		first = loc
		sub(/^.*:/, "", first)
		sub(/-.*/, "", first)
		want[path SUBSEP first] = want[path SUBSEP first] " " nf
		if ($4 == 0) opencount[fg[nf]]++
		else {
			resolved++
			if ($5 == 1) fpcount++
		}
	}
	next
}

FILENAME == ufile {
	untracked[$0] = 1
	next
}

{
	line = $0
	if (oldleft > 0 || newleft > 0) {
		c = substr(line, 1, 1)
		if (c == "\\") next
		if (c == "+") {
			newleft--
			adds[fi]++
			row("add", newln, line)
			newln++
		} else if (c == "-") {
			oldleft--
			dels[fi]++
			row("del", "", line)
		} else {
			oldleft--
			newleft--
			row("ctx", newln, line)
			newln++
		}
		next
	}
	if (line ~ /^diff --git /) { startfile(line); next }
	if (fi == 0) next
	if (line ~ /^\+\+\+ /) {
		p = line
		sub(/^\+\+\+ /, "", p)
		if (p != "/dev/null") {
			sub(/^b\//, "", p)
			sub(/[ \t]+$/, "", p)
			fpathv[fi] = p
		}
		next
	}
	if (line ~ /^@@ -/) starthunk(line)
}

END {
	print "<body data-round=\"" esc(round) "\">"
	print "<div class=\"page wide\">"
	print "<header>"
	print "<h1>Review of " esc(task) "</h1>"
	meta = ""
	if (round != "") meta = join(meta, "Round " esc(round), " · ")
	if (reviewer != "") meta = join(meta, "Reviewer " esc(reviewer), " · ")
	if (updated != "") meta = join(meta, "Updated " esc(updated), " · ")
	if (skills != "") meta = join(meta, "Skills " esc(skills), " · ")
	if (meta != "") print "<p class=\"meta\">" meta "</p>"
	print "</header>"

	nopen = opencount["red"] + 0
	if (nopen > 0)
		print "<p class=\"verdict danger\" data-open-blocking=\"" nopen "\">" nopen " open blocking finding" (nopen == 1 ? "" : "s") ". /baozi-handover is blocked.</p>"
	else
		print "<p class=\"verdict\" data-open-blocking=\"0\">No blocking finding is open.</p>"

	print "<div class=\"stats\">"
	print "<div class=\"stat\"><b>" nopen "</b><span>Open blocking</span></div>"
	print "<div class=\"stat\"><b>" (opencount["yellow"] + 0) "</b><span>Open should fix</span></div>"
	print "<div class=\"stat\"><b>" (opencount["green"] + 0) "</b><span>Open suggestions</span></div>"
	print "<div class=\"stat\"><b>" (resolved + 0) "</b><span>Resolved, " (fpcount + 0) " false positive" ((fpcount + 0) == 1 ? "" : "s") "</span></div>"
	print "</div>"

	print "<h2>Findings</h2>"
	if (nf == 0) print "<p>No findings are recorded.</p>"
	ngr = split("red yellow green", grades, " ")
	for (gi = 1; gi <= ngr; gi++) {
		g = grades[gi]
		cnt = 0
		for (i = 1; i <= nf; i++) if (fg[i] == g) cnt++
		if (cnt == 0) continue
		print "<h3>" labelof(g) " (" cnt ")</h3>"
		print "<ul>"
		for (i = 1; i <= nf; i++) {
			if (fg[i] != g) continue
			print "<li class=\"finding\" data-grade=\"" g "\" data-state=\"" fstate[i] "\" data-loc=\"" esc(floc[i]) "\">" describe(i, 1) "</li>"
		}
		print "</ul>"
	}

	print "<h2>Changes</h2>"
	if (nfiles == 0) print "<p>The diff against " esc(base) " shows no changed file.</p>"
	for (i = 1; i <= nfiles; i++) print sectionhtml(i)

	hdr = 0
	for (i = 1; i <= nf; i++) {
		if (placed[i]) continue
		if (!hdr) {
			print "<h2>Not shown in the diff</h2>"
			print "<ul>"
			hdr = 1
		}
		print "<li id=\"d" i "\">" describe(i, 2) "</li>"
	}
	if (hdr) print "</ul>"

	if (nstd > 0) {
		print "<h2>Standards not recorded</h2>"
		print "<ul>"
		for (i = 1; i <= nstd; i++) print "<li>" esc(std[i]) "</li>"
		print "</ul>"
	}

	if (nnck > 0) {
		print "<h2>Not checked</h2>"
		print "<ul>"
		for (i = 1; i <= nnck; i++) print "<li>" esc(nck[i]) "</li>"
		print "</ul>"
	}
}
