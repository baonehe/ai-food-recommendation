function esc(s) {
	gsub(/&/, "\\&amp;", s)
	gsub(/</, "\\&lt;", s)
	gsub(/>/, "\\&gt;", s)
	gsub(/"/, "\\&quot;", s)
	return s
}

function bold(s,   out) {
	out = ""
	while (match(s, /\*\*[^*]+\*\*/)) {
		out = out substr(s, 1, RSTART - 1) "<b>" substr(s, RSTART + 2, RLENGTH - 4) "</b>"
		s = substr(s, RSTART + RLENGTH)
	}
	return out s
}

function md(s,   n, part, i, out) {
	n = split(s, part, "`")
	if (n % 2 == 0) {
		part[n - 1] = part[n - 1] "`" part[n]
		n--
	}
	out = ""
	for (i = 1; i <= n; i++) {
		if (i % 2 == 0) out = out "<code>" esc(part[i]) "</code>"
		else out = out bold(esc(part[i]))
	}
	return out
}

function plural(n, word) { return n " " word (n == 1 ? "" : "s") }

function gradeof(sec) { return sec == "🔴" ? "red" : (sec == "🟡" ? "yellow" : "green") }
function clsof(g) { return g == "red" ? "danger" : (g == "yellow" ? "warning" : "success") }
function labelof(g) { return g == "red" ? "Blocking" : (g == "yellow" ? "Should fix" : "Suggestion") }

function h2(title) {
	secno++
	print "<h2><span class=\"num\">" secno "</span>" title "</h2>"
}

function row(state, label, body) {
	print "<div class=\"trust-row\"><span class=\"state " state "\"><span class=\"dot " state "\"></span>" label "</span><div>" body "</div></div>"
}

function catfile(f,   line) {
	while ((getline line < f) > 0) {
		if (line ~ /^[ \t]*<\?xml/ || line ~ /^[ \t]*<!DOCTYPE/) continue
		print line
	}
	close(f)
}

function diagram(n, title,   svg, src, line, ok, code) {
	svg = work "/d" n ".svg"
	src = work "/d" n ".mmd"
	print "<div class=\"win\">"
	print "<div class=\"win-bar\"><span class=\"dots\" aria-hidden=\"true\"><i></i><i></i><i></i></span><span class=\"win-title\">" esc(title) "</span></div>"
	print "<div class=\"diagram\">"
	ok = (getline line < svg) > 0
	close(svg)
	if (ok) catfile(svg)
	else {
		code = ""
		while ((getline line < src) > 0) code = code esc(line) "\n"
		close(src)
		print "<pre><code>" code "</code></pre>"
	}
	print "</div>"
	print "</div>"
}

function flushpara(cls) {
	if (para == "") return
	print "<p" (cls != "" ? " class=\"" cls "\"" : "") ">" md(para) "</p>"
	para = ""
	nparas++
}

function flushlist() {
	if (!inlist) return
	print "</ul>"
	inlist = 0
}

function render(key, title, mode,   i, line, item, when, k, kw, intech, pcls) {
	para = ""
	inlist = 0
	nparas = 0
	intech = 0
	for (i = 1; i <= bn[key]; i++) {
		line = bl[key, i]
		pcls = ""
		if (mode == "lead" && nparas == 0) pcls = "lead"
		if (mode == "tech" && intech && nparas == 0) pcls = "what"
		if (line ~ /^[ \t]*$/) { flushpara(pcls); continue }
		if (line ~ /^###[ \t]/) {
			flushpara(pcls); flushlist()
			if (intech) print "</div>"
			sub(/^###[ \t]+/, "", line)
			print "<div class=\"tech\">"
			print "<h3>" md(line) "</h3>"
			intech = 1
			nparas = 0
			continue
		}
		if (line ~ /^\001MERMAID\t/) {
			flushpara(pcls); flushlist()
			diagram(substr(line, 10), title)
			continue
		}
		if (mode == "learn" && line ~ /^Keywords:/) {
			flushpara(pcls); flushlist()
			sub(/^Keywords:[ \t]*/, "", line)
			k = split(line, kw, /[ \t]*·[ \t]*/)
			print "<p class=\"meta\">Keywords to look up:</p>"
			print "<ul class=\"keywords\">"
			for (item = 1; item <= k; item++) {
				gsub(/`/, "", kw[item])
				if (kw[item] != "") print "<li>" esc(kw[item]) "</li>"
			}
			print "</ul>"
			continue
		}
		if (line ~ /^[ \t]*[-*+][ \t]+/) {
			flushpara(pcls)
			item = line
			sub(/^[ \t]*[-*+][ \t]+/, "", item)
			if (mode == "decisions") {
				flushlist()
				when = ""
				if (match(item, /^[^:]+:[ \t]+/) && RLENGTH <= 40) {
					when = substr(item, 1, RLENGTH)
					item = substr(item, RLENGTH + 1)
					sub(/:[ \t]+$/, "", when)
				}
				print "<div class=\"decision\">" (when != "" ? "<p class=\"when\">" md(when) "</p>" : "") "<p>" md(item) "</p></div>"
				continue
			}
			if (!inlist) { print "<ul class=\"plain\">"; inlist = 1 }
			print "<li>" md(item) "</li>"
			continue
		}
		flushlist()
		para = para (para == "" ? "" : " ") line
	}
	flushpara(pcls)
	flushlist()
	if (intech) print "</div>"
}

function has(key,   i) {
	for (i = 1; i <= bn[key]; i++) if (bl[key, i] ~ /[^ \t]/) return 1
	return 0
}

function brief(key, title, mode) {
	if (!has(key)) return
	h2(title)
	render(key, title, mode)
}

function firstsentence(s,   cut) {
	if (match(s, /[.!?][ \t]/)) s = substr(s, 1, RSTART)
	if (length(s) > 140) {
		cut = substr(s, 1, 140)
		sub(/[ \t]+[^ \t]*$/, "", cut)
		s = cut "…"
	}
	return s
}

function stripmarks(s) {
	sub(/[ \t]+·[ \t]+(fixed in round|raised in round|false positive:|accepted:).*$/, "", s)
	return s
}

BEGIN {
	FS = "\t"
}

FILENAME == pfile {
	kind = $1
	if (kind == "ROUND") round = $2
	else if (kind == "UPDATED") updated = $2
	else if (kind == "REVIEWER") reviewer = $2
	else if (kind == "STD") {
		s = $0
		sub(/^STD\t/, "", s)
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", s)
		if (s ~ /^Comments:/) comments = s
		else std[++nstd] = s
	} else if (kind == "NCK") {
		s = $0
		sub(/^NCK\t/, "", s)
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", s)
		nck[++nnck] = s
	} else if (kind == "ROLLOUT") {
		s = $0
		sub(/^ROLLOUT\t/, "", s)
		sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", s)
		rollout[++nrollout] = s
	} else if (kind == "OK") {
		item = $6
		nf++
		fg[nf] = gradeof($2)
		fdom[nf] = $3
		fstate[nf] = ($4 == 1) ? (($5 == 1) ? "false-positive" : "resolved") : "open"
		fraised[nf] = $7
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
		if ($4 == 0) opencount[fg[nf]]++
		else {
			resolved++
			if ($5 == 1) fpcount++
		}
	}
	next
}

FILENAME == bfile {
	if ($0 ~ /^##[ \t]/ && $0 !~ /^###/) {
		bkey = tolower($0)
		sub(/^##[ \t]+/, "", bkey)
		gsub(/[ \t]+$/, "", bkey)
		hasbrief = 1
		next
	}
	if ($0 ~ /^#[ \t]/ || bkey == "") next
	bl[bkey, ++bn[bkey]] = $0
	next
}

FILENAME == nfile {
	nfiles++
	fadd[nfiles] = $1
	fdel[nfiles] = $2
	fpath[nfiles] = $3
	next
}

FILENAME == sfile { inscope[$0] = 1; scoped = 1; next }

FILENAME == afile { if ($0 != "") { after[$0] = 1; nafter++ } next }

FILENAME == cfile { if ($0 != "") commits[++ncommits] = $0; next }

FILENAME == tfile {
	if (!tstatus && $0 ~ /^>[ \t]*\[![A-Z]+\][ \t]+[^ \t]/) {
		tstatus = $0
		sub(/^>[ \t]*\[![A-Z]+\][ \t]+/, "", tstatus)
		sub(/[ \t]+$/, "", tstatus)
	}
	if (truns == "" && match($0, /Tests run `[0-9]+`/)) truns = substr($0, RSTART + 11, RLENGTH - 12)
	if (tupdated == "" && match($0, /Updated `[^`]+`/)) tupdated = substr($0, RSTART + 9, RLENGTH - 10)
	if ($0 ~ /^## /) incases = ($0 ~ /^## Cases/)
	if (incases && $0 ~ /^- \[[xX]\]/) { tpass++; tcases++ }
	else if (incases && $0 ~ /^- \[ \]/) tcases++
	next
}

END {
	print "<body data-round=\"" esc(round) "\">"
	print "<header class=\"topbar\">"
	print "<div class=\"topbar-inner\">"
	print "<span class=\"wordmark\">"
	catfile(wordmark)
	print "</span>"
	print "<a class=\"brand\" href=\"#\" aria-label=\"Back to top\">"
	print "<svg width=\"24\" height=\"24\" viewBox=\"0 0 32 32\" role=\"img\" aria-label=\"Baozi\"><path d=\"M4 21.5C4 14 9.4 8.5 16 8.5S28 14 28 21.5c0 1.9-1.4 3.3-3.3 3.3H7.3C5.4 24.8 4 23.4 4 21.5z\" fill=\"rgb(11,110,153)\"/><path d=\"M16 9.5c-.6 3.6-.6 7.2 0 10.5M16 9.5c-2.6 2-4.4 5-5.2 9M16 9.5c2.6 2 4.4 5 5.2 9M16 9.5c-4.6 1.6-7.6 4.4-9 7.6M16 9.5c4.6 1.6 7.6 4.4 9 7.6\" fill=\"none\" stroke=\"#fff\" stroke-width=\"1.4\" stroke-linecap=\"round\" opacity=\".9\"/><ellipse cx=\"16\" cy=\"8.6\" rx=\"2.4\" ry=\"1.5\" fill=\"rgb(11,110,153)\" stroke=\"#fff\" stroke-width=\"1.3\"/></svg>"
	print "</a>"
	print "</div>"
	print "</header>"
	print "<div class=\"page rv\">"
	print "<header>"
	print "<h1>Review of " esc(task) "</h1>"
	meta = ""
	if (branch != "") meta = "Branch <code>" esc(branch) "</code> into <code>" esc(baseref) "</code>"
	else meta = "Base <code>" esc(baseref) "</code>"
	print "<p class=\"meta\">" meta "</p>"
	print "</header>"

	nopen = opencount["red"] + 0
	nyellow = opencount["yellow"] + 0
	ngreen = opencount["green"] + 0
	counts = plural(nyellow, "should-fix finding") " and " plural(ngreen, "suggestion") " open."
	if (nopen > 0) {
		print "<p class=\"verdict danger\" data-open-blocking=\"" nopen "\" data-changed-after=\"" (nafter + 0) "\">" nopen " open blocking finding" (nopen == 1 ? "" : "s") ". /baozi-handover is blocked.<small>" counts "</small></p>"
	} else if (nafter > 0) {
		print "<div class=\"verdict warning\" data-open-blocking=\"0\" data-changed-after=\"" nafter "\">No blocking finding is open, but the review is out of date"
		print "<small>" plural(nafter, "file") " changed after round " esc(round) ", and no round has read them. Run <code>/baozi-review</code> again before <code>/baozi-handover</code>.</small>"
		if (ncommits > 0) {
			print "<ul>"
			for (i = 1; i <= ncommits; i++) {
				split(commits[i], c, "\t")
				print "<li><code>" esc(c[1]) "</code> " esc(c[2]) " " md(c[3]) "</li>"
			}
			print "</ul>"
		}
		print "</div>"
	} else {
		print "<p class=\"verdict\" data-open-blocking=\"0\" data-changed-after=\"0\">No blocking finding is open.<small>" counts "</small></p>"
	}
	if (!hasbrief) print "<p class=\"meta\">No <code>review-brief.md</code> yet. <code>/baozi-review</code> writes it in its next round.</p>"

	brief("what this pr does", "What this PR does", "lead")
	brief("techniques", "Solution and techniques", "tech")
	brief("business flow", "Business flow, before and after", "lead")

	h2("How far to trust it")
	print "<div class=\"trust\">"
	if (nafter > 0) {
		body = "<p>" plural(nafter, "file") " changed after round " esc(round) ":</p><ul>"
		for (f in after) body = body "<li><code>" esc(f) "</code></li>"
		row("danger", "Review", body "</ul>")
	} else row("success", "Review", "<p>Round " esc(round) (reviewer != "" ? " by " esc(reviewer) : "") (updated != "" ? " on " esc(updated) : "") " read the change as it stands.</p>")
	if (tstatus == "") row("warning", "Tests", "<p>No <code>test-report.md</code> yet.</p>")
	else {
		st = (tstatus ~ /^Pass/) ? "success" : "danger"
		body = "<p>" esc(tstatus) (tupdated != "" ? " on " esc(tupdated) : "") (truns != "" ? ", " plural(truns, "test") " run" : "") "."
		if (nafter > 0 && tstatus ~ /^Pass/) { st = "warning"; body = body " The run came before the files above changed." }
		body = body "</p>"
		if (tcases > 0) {
			body = body "<p>" tpass " of " tcases " acceptance criteria have a passing test.</p>"
			if (tpass < tcases && st == "success") st = "warning"
		}
		row(st, "Tests", body)
	}
	if (nnck > 0) {
		body = "<ul>"
		for (i = 1; i <= nnck; i++) body = body "<li>" md(nck[i]) "</li>"
		row("warning", "Not checked", body "</ul>")
	}
	if (nstd > 0) {
		body = "<ul>"
		for (i = 1; i <= nstd; i++) body = body "<li>" md(std[i]) "</li>"
		row("warning", "Standards not recorded", body "</ul>")
	}
	if (comments != "") row("success", "Comments", "<p>" md(comments) "</p>")
	if (nrollout > 0) {
		body = "<ul>"
		for (i = 1; i <= nrollout; i++) body = body "<li>" md(rollout[i]) "</li>"
		row("warning", "Rollout review", body "</ul>")
	}
	print "</div>"

	brief("trade-offs", "Trade-offs", "")
	brief("developer decisions", "Developer decisions", "decisions")

	nopenall = nopen + nyellow + ngreen
	h2("Findings")
	if (nf == 0) print "<p>No findings are recorded.</p>"
	else if (nopenall == 0) print "<p>No finding is open.</p>"
	ngr = split("red yellow green", grades, " ")
	for (gi = 1; gi <= ngr; gi++) {
		for (i = 1; i <= nf; i++) {
			if (fg[i] != grades[gi] || fstate[i] != "open") continue
			print "<div class=\"card " clsof(fg[i]) " finding\" data-grade=\"" fg[i] "\" data-state=\"open\" data-loc=\"" esc(floc[i]) "\">"
			print "<div class=\"card-head\"><span class=\"grade\"><span class=\"dot " clsof(fg[i]) "\"></span>" labelof(fg[i]) "</span><span class=\"tag\">" esc(fdom[i]) "</span><span class=\"loc\">" esc(floc[i]) "</span><span class=\"round\">raised in round " esc(fraised[i]) "</span></div>"
			print "<p>" md(stripmarks(ftext[i])) "</p>"
			print "</div>"
		}
	}
	if (resolved > 0) {
		print "<details class=\"fixed\">"
		print "<summary>" plural(resolved, "closed finding") (fpcount > 0 ? ", " fpcount " of them false positive" (fpcount == 1 ? "" : "s") : "") "</summary>"
		for (gi = 1; gi <= ngr; gi++) {
			for (i = 1; i <= nf; i++) {
				if (fg[i] != grades[gi] || fstate[i] == "open") continue
				when = fstate[i] == "false-positive" ? "false positive" : "fixed"
				if (fstate[i] == "resolved" && match(ftext[i], /fixed in round [0-9]+/)) when = substr(ftext[i], RSTART, RLENGTH)
				print "<details class=\"fixed-item finding\" data-grade=\"" fg[i] "\" data-state=\"" fstate[i] "\" data-loc=\"" esc(floc[i]) "\">"
				print "<summary><span class=\"dot " clsof(fg[i]) "\"></span><span class=\"loc\">" esc(fdom[i]) " · " esc(floc[i]) "</span><span class=\"when\">" esc(when) "</span><span class=\"first\">" md(firstsentence(stripmarks(ftext[i]))) "</span></summary>"
				print "<div class=\"body\"><p>" md(ftext[i]) "</p><p class=\"meta\">" labelof(fg[i]) " · raised in round " esc(fraised[i]) "</p></div>"
				print "</details>"
			}
		}
		print "</details>"
	}

	h2("Files changed (" (nfiles + 0) ")")
	if (nfiles == 0) print "<p>The diff against <code>" esc(baseref) "</code> changes no file.</p>"
	else {
		print "<div class=\"scroll\"><table class=\"files\">"
		print "<thead><tr><th>File</th><th>Lines</th>" (scoped ? "<th>In plan scope</th>" : "") (nafter > 0 ? "<th>After the review</th>" : "") "</tr></thead>"
		print "<tbody>"
		for (i = 1; i <= nfiles; i++) {
			lines = (fadd[i] == "-") ? "binary" : "<span class=\"add\">+" fadd[i] "</span>" (fdel[i] > 0 ? " <span class=\"del\">−" fdel[i] "</span>" : "")
			cells = "<td class=\"path\">" esc(fpath[i]) "</td><td class=\"num\">" lines "</td>"
			if (scoped) cells = cells "<td>" (fpath[i] in inscope ? "<span class=\"dot success\"></span>Yes" : "<span class=\"dot danger\"></span>No") "</td>"
			if (nafter > 0) cells = cells "<td>" (fpath[i] in after ? "<span class=\"dot warning\"></span>Changed" : "") "</td>"
			print "<tr data-file=\"" esc(fpath[i]) "\">" cells "</tr>"
		}
		print "</tbody></table></div>"
	}

	brief("what to learn", "What to learn from it", "learn")
}
