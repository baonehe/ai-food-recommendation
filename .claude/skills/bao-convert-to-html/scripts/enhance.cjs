'use strict';
// Pure string transforms on the HTML crossnote exports. Nothing here needs
// crossnote, so tests/convert_to_html_test.sh runs these on any machine with
// Node.

const crypto = require('node:crypto');

const GENERATOR = 'bao-convert-to-html';
const MARKER = `<meta name="generator" content="${GENERATOR}">`;

// Inline blocks at least this large move to a shared file in folder mode.
// The bundled mermaid.min.js is about 5.5 MB and the KaTeX CSS about 370 KB;
// the viewer and the theme CSS stay inline.
const ASSET_MIN = 50000;

// The bundled mermaid.min.js contains text such as "</head>" and "<body". So
// every search for a place to edit runs on a copy where each script and style
// body is blanked to spaces of the same length: offsets still line up with the
// real HTML, and nothing inside a block can match.
function mask(html) {
	return html.replace(
		/(<(script|style)\b[^>]*>)([\s\S]*?)(<\/\2>)/gi,
		(_, open, _tag, body, close) => open + ' '.repeat(body.length) + close,
	);
}

// Like String.replace, but only matches outside script and style bodies.
function replaceOutside(html, re, fn) {
	const edits = [];
	mask(html).replace(re, (...m) => {
		const offset = m[m.length - 2];
		const text = html.slice(offset, offset + m[0].length);
		edits.push([offset, m[0].length, fn(text)]);
		return m[0];
	});
	for (let i = edits.length - 1; i >= 0; i--) {
		const [at, len, by] = edits[i];
		html = html.slice(0, at) + by + html.slice(at + len);
	}
	return html;
}

function insertAt(html, re, text, { after = false, last = false } = {}) {
	const masked = mask(html);
	const flags = re.flags.includes('g') ? re.flags : re.flags + 'g';
	const found = [...masked.matchAll(new RegExp(re.source, flags))];
	if (!found.length) return null;
	const m = last ? found[found.length - 1] : found[0];
	const at = after ? m.index + m[0].length : m.index;
	return html.slice(0, at) + text + html.slice(at);
}

function isGenerated(html) {
	return html.includes(MARKER);
}

function markGenerated(html) {
	if (isGenerated(html)) return html;
	return insertAt(html, /<head[^>]*>/i, `\n${MARKER}`, { after: true }) || MARKER + html;
}

// A relative link to a .md file points at the page this run writes for it.
// Links with a scheme, protocol-relative links, and in-page anchors stay.
function rewriteMdLinks(html) {
	const link = /(\shref=")(?![a-z][a-z0-9+.-]*:|\/\/|#)([^"#?]*?)\.md((?:[?#][^"]*)?)"/i;
	return replaceOutside(html, new RegExp(link.source, 'gi'), (text) =>
		text.replace(link, (_, lead, file, rest) => `${lead}${file}.html${rest}"`),
	);
}

function assetName(content, ext) {
	return crypto.createHash('sha1').update(content).digest('hex').slice(0, 12) + ext;
}

// Moves each large inline <script> and <style> into assets/, named by a hash
// of its content, so every page in a folder shares one copy. `prefix` is the
// relative path from the page back to the output root. `write(name, content)`
// is called once per block; writing the same name twice is harmless.
function extractAssets(html, prefix, write) {
	html = html.replace(/<script([^>]*)>([\s\S]*?)<\/script>/gi, (whole, attrs, body) => {
		if (/\ssrc=/i.test(attrs) || body.length < ASSET_MIN) return whole;
		const name = assetName(body, '.js');
		write(name, body);
		return `<script${attrs} src="${prefix}assets/${name}"></script>`;
	});
	return html.replace(/<style([^>]*)>([\s\S]*?)<\/style>/gi, (whole, attrs, body) => {
		if (body.length < ASSET_MIN) return whole;
		const name = assetName(body, '.css');
		write(name, body);
		return `<link rel="stylesheet" href="${prefix}assets/${name}">`;
	});
}

function decodeEntities(s) {
	return s
		.replace(/&#x([0-9a-f]+);/gi, (_, h) => String.fromCodePoint(parseInt(h, 16)))
		.replace(/&#(\d+);/g, (_, d) => String.fromCodePoint(Number(d)))
		.replace(/&quot;/g, '"')
		.replace(/&#39;|&apos;/g, "'")
		.replace(/&lt;/g, '<')
		.replace(/&gt;/g, '>')
		.replace(/&nbsp;/g, ' ')
		.replace(/&amp;/g, '&');
}

function stripTags(s) {
	return decodeEntities(s.replace(/<[^>]*>/g, ' ')).replace(/\s+/g, ' ').trim();
}

// The inner text of the first element matching `re` outside any script or
// style, or null.
function firstOutside(html, re) {
	const m = mask(html).match(re);
	return m ? stripTags(html.slice(m.index, m.index + m[0].length).replace(re, '$1')) : null;
}

function pageTitle(html) {
	return firstOutside(html, /<h1[^>]*>([\s\S]*?)<\/h1>/i) || firstOutside(html, /<title[^>]*>([\s\S]*?)<\/title>/i) || '';
}

// The readable text of a page, for the folder search index.
function pageText(html) {
	const start = mask(html).search(/<body[\s>]/i);
	const body = start >= 0 ? html.slice(start) : html;
	return stripTags(body.replace(/<(script|style)\b[^>]*>[\s\S]*?<\/\1>/gi, ' '));
}

// Adds the table of contents and search box. `site` is set in folder mode:
// { prefix, self }, where prefix leads back to the output root and self is
// this page's path from that root.
function injectViewer(html, { css, js, site }) {
	const style = `<style id="bao-viewer-css">\n${css}\n</style>`;
	let scripts = '';
	if (site) {
		scripts += `<script src="${site.prefix}assets/search-index.js"></script>\n`;
		scripts += `<script>window.BAO_ROOT = ${JSON.stringify(site.prefix)}; window.BAO_SELF = ${JSON.stringify(site.self)};</script>\n`;
	}
	scripts += `<script id="bao-viewer">\n${js}\n</script>`;
	html = insertAt(html, /<\/head>/i, `${style}\n`) || style + html;
	return insertAt(html, /<\/body>/i, `${scripts}\n`, { last: true }) || html + scripts;
}

module.exports = {
	GENERATOR,
	MARKER,
	isGenerated,
	markGenerated,
	rewriteMdLinks,
	extractAssets,
	pageTitle,
	pageText,
	injectViewer,
};
