#!/usr/bin/env node
'use strict';
// Convert one Markdown file, or every Markdown file in a folder, to HTML that
// opens offline, laid out for a browser in the theme's colours. --plain keeps
// the Markdown Preview Enhanced look and leaves out the sidebar.
//
//   node convert.cjs <file.md | folder> [--out <path>] [--plain]
//
// Prints one JSON line. Exit: 0 ok, 1 conversion error, 2 usage,
// 3 crossnote missing (run html-export-check.sh), 4 the output path holds
// something this script did not write.

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const e = require('./enhance.cjs');

const SKILL = path.resolve(__dirname, '..');
const THEME = path.resolve(SKILL, '../../templates/theme');
const HOME = process.env.BAOOS_HOME || path.join(os.homedir(), '.baoos');
const CROSSNOTE = path.join(HOME, 'html-export', 'node_modules', 'crossnote');
const FOLDER_MARK = '.bao-convert-to-html';

function done(code, result) {
	process.stdout.write(JSON.stringify(result) + '\n');
	process.exit(code);
}

function parseArgs(argv) {
	const args = { input: null, out: null, plain: false };
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === '--plain') args.plain = true;
		else if (a === '--out') args.out = argv[++i];
		else if (a.startsWith('-') || args.input) {
			done(2, { status: 'error', reason: 'usage', usage: 'convert.cjs <file.md | folder> [--out <path>] [--plain]' });
		} else args.input = a;
	}
	if (!args.input || (argv.includes('--out') && !args.out)) {
		done(2, { status: 'error', reason: 'usage', usage: 'convert.cjs <file.md | folder> [--out <path>] [--plain]' });
	}
	return args;
}

// The theme's Mermaid file is the object-literal fragment theme-install.sh
// splices into MPE's config.js, so it is read the same way here.
function themeConfig(plain) {
	const fragment = fs.readFileSync(path.join(THEME, 'mermaid.js'), 'utf8');
	const config = new Function(`return ({${fragment}\n})`)();
	return {
		globalCss: fs.readFileSync(path.join(THEME, 'style.less'), 'utf8'),
		mermaidConfig: plain ? config.mermaidConfig : require(path.join(SKILL, 'assets', 'diagram.cjs')),
	};
}

// crossnote logs progress on stdout, which would corrupt the JSON result.
async function quietly(fn) {
	const saved = { log: console.log, info: console.info, warn: console.warn };
	console.log = console.info = console.warn = (...a) => process.stderr.write(a.join(' ') + '\n');
	try {
		return await fn();
	} finally {
		Object.assign(console, saved);
	}
}

async function openNotebook(dir, plain) {
	const { Notebook } = require(CROSSNOTE);
	return Notebook.init({
		notebookPath: dir,
		config: {
			...themeConfig(plain),
			breakOnSingleNewLine: true,
			// A Markdown file can carry {cmd=true} code chunks. Converting a
			// file must never run them.
			enableScriptExecution: false,
		},
	});
}

async function render(notebook, rel) {
	const engine = notebook.getNoteMarkdownEngine(rel);
	return engine.htmlExportDocument({ offline: true, embedLocalImages: true, runAllCodeChunks: false });
}

function viewer() {
	return {
		css: fs.readFileSync(path.join(SKILL, 'assets', 'viewer.css'), 'utf8'),
		js: fs.readFileSync(path.join(SKILL, 'assets', 'viewer.js'), 'utf8'),
	};
}

function refuse(target) {
	done(4, { status: 'error', reason: 'not-generated', path: target, message: 'The output path holds something bao-convert-to-html did not write. Choose another --out, or move it first.' });
}

async function convertFile(input, args) {
	const out = path.resolve(args.out || input.replace(/\.(md|markdown)$/i, '') + '.html');
	if (fs.existsSync(out) && !e.isGenerated(fs.readFileSync(out, 'utf8'))) refuse(out);

	const notebook = await openNotebook(path.dirname(input), args.plain);
	let html = await render(notebook, path.basename(input));
	html = e.markGenerated(html);
	if (!args.plain) html = e.injectViewer(html, viewer());

	fs.mkdirSync(path.dirname(out), { recursive: true });
	fs.writeFileSync(out, html);
	return { status: 'ok', mode: 'file', output: out, bytes: Buffer.byteLength(html) };
}

function markdownFiles(dir, skip) {
	const found = [];
	(function walk(d) {
		for (const entry of fs.readdirSync(d, { withFileTypes: true })) {
			const full = path.join(d, entry.name);
			if (entry.name.startsWith('.') || entry.name === 'node_modules' || full === skip) continue;
			if (entry.isDirectory()) walk(full);
			else if (/\.(md|markdown)$/i.test(entry.name)) found.push(path.relative(dir, full));
		}
	})(dir);
	return found.sort();
}

// Clears what an earlier run wrote, and nothing else: generated pages and
// assets/. Anything else someone put in the folder stays.
function clearPrevious(out) {
	fs.rmSync(path.join(out, 'assets'), { recursive: true, force: true });
	(function walk(d) {
		for (const entry of fs.readdirSync(d, { withFileTypes: true })) {
			const full = path.join(d, entry.name);
			if (entry.isDirectory()) walk(full);
			else if (entry.name.endsWith('.html') && e.isGenerated(fs.readFileSync(full, 'utf8'))) fs.rmSync(full);
		}
	})(out);
}

async function convertFolder(input, args) {
	const out = path.resolve(args.out || input.replace(/[\\/]+$/, '') + '-html');
	if (out === input || out.startsWith(input + path.sep)) {
		done(2, { status: 'error', reason: 'usage', message: '--out must be outside the folder being converted.' });
	}
	if (fs.existsSync(out)) {
		const owned = fs.existsSync(path.join(out, FOLDER_MARK));
		if (!owned && fs.readdirSync(out).length) refuse(out);
		if (owned) clearPrevious(out);
	}
	fs.mkdirSync(path.join(out, 'assets'), { recursive: true });
	fs.writeFileSync(path.join(out, FOLDER_MARK), 'Written by bao-convert-to-html. A rerun replaces the pages and assets/ in this folder.\n');

	const files = markdownFiles(input, out);
	const notebook = await openNotebook(input, args.plain);
	const written = new Set();
	const writeAsset = (name, content) => {
		if (written.has(name)) return;
		fs.writeFileSync(path.join(out, 'assets', name), content);
		written.add(name);
	};
	const view = args.plain ? null : viewer();
	const index = [];

	for (const rel of files) {
		const self = rel.replace(/\.(md|markdown)$/i, '.html').split(path.sep).join('/');
		const prefix = '../'.repeat(self.split('/').length - 1);
		let html = await render(notebook, rel);
		html = e.markGenerated(html);
		html = e.rewriteMdLinks(html);
		index.push({ p: self, t: e.pageTitle(html) || self, x: e.pageText(html) });
		if (view) html = e.injectViewer(html, { ...view, site: { prefix, self } });
		html = e.extractAssets(html, prefix, writeAsset);
		const target = path.join(out, ...self.split('/'));
		fs.mkdirSync(path.dirname(target), { recursive: true });
		fs.writeFileSync(target, html);
	}

	if (view) {
		fs.writeFileSync(path.join(out, 'assets', 'search-index.js'), `window.BAO_PAGES = ${JSON.stringify(index)};\n`);
	}

	// index.html opens the folder's README, or its first page, unless the
	// folder has its own index.md.
	const pagesOut = index.map((p) => p.p);
	if (!pagesOut.includes('index.html') && pagesOut.length) {
		const start = pagesOut.find((p) => /^readme\.html$/i.test(p)) || pagesOut[0];
		fs.writeFileSync(
			path.join(out, 'index.html'),
			`<!doctype html>\n<html><head><meta charset="utf-8">\n${e.MARKER}\n<meta http-equiv="refresh" content="0; url=${start}"><title>${start}</title></head>\n<body><a href="${start}">${start}</a></body></html>\n`,
		);
	}

	return { status: 'ok', mode: 'folder', output: out, pages: files.length, assets: written.size };
}

(async () => {
	const args = parseArgs(process.argv.slice(2));
	if (!fs.existsSync(path.join(CROSSNOTE, 'package.json'))) {
		done(3, { status: 'error', reason: 'crossnote-missing', message: 'Run sh .claude/scripts/html-export-check.sh for the install command.' });
	}
	const input = path.resolve(args.input);
	if (!fs.existsSync(input)) done(2, { status: 'error', reason: 'not-found', path: input });

	const result = await quietly(() =>
		fs.statSync(input).isDirectory() ? convertFolder(input, args) : convertFile(input, args),
	);
	done(0, result);
})().catch((err) => done(1, { status: 'error', reason: 'conversion-failed', message: String((err && err.stack) || err) }));
