---
name: bao-convert-to-html
description: Convert a Markdown file, or a whole folder such as knowledge-base/, into HTML that opens offline, with a table of contents and a search box. Use whenever the user wants to share, export, or open Markdown outside VS Code, asks for an HTML version of a doc, the task dashboard, or the knowledge base, wants docs turned into web pages or a website, wants something they can send to a client or open in a browser, or runs /b-convert-to-html. Not for a static SVG of one Mermaid diagram, which is bao-diagram's job. Not for a new page written from scratch, which is bao-html-page.
---

# Markdown to HTML

The HTML comes from crossnote, the engine Markdown Preview Enhanced (MPE) renders with, configured with this theme's `.claude/templates/theme/style.less`, so the page keeps the theme's colours. Its layout is built for a browser. A sidebar holds the search box and the contents. Prose keeps a readable column, while tables and diagrams get a wider one. A table that cannot fit scrolls sideways and never breaks a word, and a diagram sits on its own card in the callout palette from `assets/diagram.cjs`. A browser opens the result with no network access.

| Input | Default output | What it contains |
| --- | --- | --- |
| `docs/guide.md` | `docs/guide.html`, next to the source | One self-contained file of about 6 MB when the page has Mermaid, since the Mermaid library is embedded |
| `knowledge-base/` | `knowledge-base-html/`, beside the folder | One page per Markdown file in the same tree, `index.html`, and `assets/` holding one shared copy of the Mermaid library and the search index |

Every page gets a table of contents and a search box. Search ignores accents, so `cho khach` finds "chờ khách". It hides list items and table rows that do not match, which turns the task dashboard into a filter. In a folder it also lists matches on other pages. Press `/` to focus it and `Esc` to clear it. `--plain` leaves out the sidebar and the browser layout, and keeps the MPE preview's look and `.claude/templates/theme/mermaid.js`. `bao-docs` renders with it to check how a page looks in the preview.

## Before converting

Run `sh .claude/scripts/html-export-check.sh`.

If it exits 1, show its output and ask the user whether to run the install command it prints. The install is about 620 MB, happens once, and lands in `~/.baoos/html-export/`, outside every project. Run it only after an explicit yes. Never install with `sudo` or `-g`, and never install into the project.

crossnote is pinned to one version. The script calls its library API, which has no stability promise, so an upgrade is a change to this skill, tested first.

## Convert

```sh
node .claude/skills/bao-convert-to-html/scripts/convert.cjs <file.md | folder> [--out <path>] [--plain]
```

It prints one JSON line.

| Exit | Meaning | What to do |
| --- | --- | --- |
| 0 | Done. `output` is the file or folder written | Report it |
| 1 | crossnote failed. `message` has the error | Show the message. Do not retry with other flags blindly |
| 2 | Usage, a missing input, or `--out` inside the folder being converted | Fix the arguments |
| 3 | crossnote is not installed | Go back to "Before converting" |
| 4 | The output path holds a file or folder this skill did not write | Ask the user for another `--out`. Never delete or move what is there |

The script overwrites only what it wrote before. It marks each page with `<meta name="generator" content="bao-convert-to-html">` and each output folder with a `.bao-convert-to-html` file. A rerun on a folder replaces its pages and `assets/` and leaves every other file there alone.

## Rules

- The HTML is a derived file. To change it, edit the Markdown and convert again. Its colours come from `style.less`, which also paints the MPE preview. Its layout lives in `assets/viewer.css` and `assets/viewer.js`, and its diagram colours in `assets/diagram.cjs`. A change to those three leaves the preview alone.
- When the input is under `.claude/`, pass an `--out` outside `.claude/`. Every upgrade replaces that folder.
- Code chunks such as `{cmd=true}` never run. The script disables script execution, because converting a file should not execute it.
- Do not add the output to `.gitignore` or commit it unless the user asks.

## Before the user sends it

- A single file keeps its links to other Markdown files as `.md` links, which do not open once the HTML travels alone. The task dashboard links to every task's `requirement.md`. When the reader needs those pages, offer to convert the folder instead.
- `knowledge-base/tasks/` is the team's work log: requirements, progress notes, hold reasons. Before a knowledge-base export leaves the team, say so, and offer to convert only the pages the reader needs.
- A zipped folder has to be extracted before `index.html` is opened. Opened from inside the zip, a page cannot reach `assets/`, so diagrams and search stop working. Tell the user to pass that on.

## Output shape

```text
✓ knowledge-base/ → knowledge-base-html/ (42 pages)
  Open knowledge-base-html/index.html in a browser. It works offline.
```
