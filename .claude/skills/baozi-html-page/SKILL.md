---
name: baozi-html-page
description: Write one self-contained HTML page, new or rebuilt from a Markdown file, such as an explainer with diagrams, a status report, a comparison of options, or a small editor. Use when the user wants an HTML page, a visual report, or a Markdown file turned into HTML.
---

# HTML page

Writes one HTML file that opens offline in any browser. The page loads nothing from the network, and its stylesheet is `assets/page.css`, the one `/baozi-review` uses for its review page. Its colors come from the theme's `style.less`, so a page looks like the rest of the project's documents.

## Before writing

1. Name the reader and what they do once they have read the page. When that takes more than one sentence, ask the user before drawing anything.
2. List the sources the page draws on, such as files, command output, and numbers. Every fact on the page comes from one of them.
3. When a fact belongs in `knowledge-base/`, have it written there as Markdown first, through `/baozi-knowledge`. The page shows the fact and never owns it.

## From a Markdown file

Run the template script. It renders the whole file as a reading page, in the Markdown's own order:

```bash
sh .claude/scripts/md-page.sh <file.md> <page.html>
```

The script fills `assets/md-page/template.html` and prints the page path. The page carries the Markdown as base64 and renders it in the browser, so the Markdown file stays the owner. When a fact changes, change the Markdown and run the script again.

| Part of the page | What it shows |
| --- | --- |
| Top bar, left | The word baozi with waves running through it, a sun, and a palm, 80px from the left edge |
| Top bar, left, shark | The shark, tongue out and winking, floats still in the sea beside the word. Hidden below 1360px |
| Top bar, center | The Baozi icon, which scrolls to the top, and a search button that `Ctrl K` or `/` opens |
| Search | Matches with or without Vietnamese diacritics, and jumps to the block |
| Left column | The H2 sections, numbered, with the section in view highlighted |
| Right column | The H3 and H4 headings of the section in view, and what the section holds |
| Code block | A window bar with three dots, the language, and a copy icon |
| Code colors | Prism, with the token palette of the theme's `style.less` |
| End of the content | A beach scene on white, as wide as the column: the shark in sunglasses on a towel, leaping dolphins, a crab, a snail, shells, a sun, and palms |
| Callout and table | The same window bar. A callout's bar names its type, and a table's bar holds only the dots |
| Diagram | The same window bar with a Phóng to button. A click opens the diagram full screen, where the wheel, a pinch, `+`, `-`, and `0` zoom it, a drag moves it, and `Esc` closes it. `#zoom-2` in the URL opens the second diagram that way |

| File in `assets/md-page/` | What it holds |
| --- | --- |
| `template.html` | The layout, the styles, the Markdown renderer, and the search |
| `nunito-sans.css` | Nunito Sans as embedded `@font-face` rules, licensed in `nunito-sans-OFL.txt` |
| `prism.min.js` | Prism 1.30.0 core and 13 languages, licensed in `prism-LICENSE.txt` |
| `wordmark.svg` | The word baozi and the resting shark, inlined so the text uses Nunito Sans. It stays still under reduced motion |
| `beach.svg` | The animated beach scene that ends the content, left out of print. It stays still under reduced motion |

A ` ```svg ` fence becomes the drawing, in a frame with the window bar. The page removes its scripts, its event handlers, and every link that leaves the drawing. A fence that does not parse as SVG stays code.

A ` ```mermaid ` fence becomes a drawing too when the `agentic-mermaid` CLI is installed: `md-page.sh` renders it through `.claude/scripts/agentic-mermaid-render.sh` and embeds the SVG. Without the CLI, or when a render fails, the fence stays code and the script says how many stayed. The Markdown file itself is never changed.

Raw HTML stays text. A line break inside a paragraph stays a break, as in Markdown Preview Enhanced.

### Rebuild by hand

Rebuild the page in this skill's own shape when the reader needs another order, such as a verdict the Markdown puts last, or a Mermaid diagram drawn as SVG.

1. Read the whole file and list every claim, number, command, path, and decision in it. The page keeps each one and adds none.
2. Order the page by Page shape below. A verdict, a `[!SUMMARY]`, or the numbers that matter go first, even when the Markdown puts them last.
3. Rebuild each part:

   | Markdown | Page |
   | --- | --- |
   | A table | A table, inside `.scroll` when it may be wider than a phone |
   | A ` ```mermaid ` fence | An inline SVG drawn as Diagrams below says |
   | A `[!WARNING]` or `[!DANGER]` callout | A `.verdict.warning` or `.verdict.danger` paragraph |
   | Any other callout | A paragraph that opens with a bold sentence |
   | A status word in a table cell | A `.dot` with the same word next to it |
   | `## Related` | Links in the `footer` |

4. Name the Markdown file and its `Updated` date in the `footer`.
5. One Markdown file makes one page. For a folder, ask which files the reader needs.
6. The Markdown file stays the owner. When a fact changes, change the Markdown and rebuild the page from it.

## Page shape

1. The verdict, or the 3 or 4 numbers that matter, comes first. Use `.verdict` for a verdict and `.stats` with `.stat` cards for numbers.
2. Each section opens with a bold sentence that carries its number or claim. The detail follows.
3. A `footer` names the sources and the time the page was made.
4. The head holds `meta charset`, `meta viewport`, and a `title` with text, because `html-check.sh` fails a page without them.

```html
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>One-line title</title>
<style>assets/page.css, pasted whole</style>
</head>
<body>
<div class="page">
<header><h1>One-line title</h1><p class="meta">Who it is for, and the date</p></header>
<p class="verdict">The verdict.</p>
<h2>Section</h2>
<footer>Sources and the time this page was made.</footer>
</div>
</body>
</html>
```

## Style

These rules cover a page written by hand. A page from `md-page.sh` takes its styles from the template.

1. Copy `assets/page.css` whole into one `style` element. Write no second stylesheet and no `@import`.
2. Keep text inside `.page`, which holds a readable column. Use `.page.wide` only for a board or a wide table.
3. Every color carries a word next to it, because a reader may not tell the colors apart. Add a `.legend` when a color encodes something.
4. A table holds rows of the same kind of thing. Put a table that may be wider than a phone in a `.scroll` element.
5. Take a color from the stylesheet's variables, such as `rgb(var(--ds-danger))`, and write no hex value of your own.

## Diagrams

1. Draw each diagram as inline SVG with a `viewBox`, `role="img"`, and an `aria-label` that says what it shows.
2. Label each value in the drawing. Color only the point the reader must notice, and draw the rest in `--ds-ink-soft` or `--ds-border-strong`.
3. Put the SVG in a `figure` and add a one-line `figcaption` that says what to notice.
4. For architecture work, draw the before and after shapes, such as a cross-section of layers, interface size against implementation size, or a collapsed call graph, and say in the caption what changed.
5. The page loads nothing from the network, so it cannot run Mermaid. Draw the shape in SVG, or write it in a Markdown file as a ` ```svg ` or ` ```mermaid ` fence and build the page with `md-page.sh`.

## Editors

An editor is a page the user changes and then hands back, such as a board that ranks items or a form that fills a template.

1. One primary button copies the result as Markdown, JSON, or a prompt the next Claude step reads. Name the format on the button.
2. Copy with `navigator.clipboard`. When it is missing or rejects, select the text inside a `textarea` and tell the user to copy it by hand, because a page opened from disk may have no clipboard.
3. Add a Reset button that returns every control to its starting value.
4. The page saves nothing to disk and calls no server. Its state lives in the page until the user copies it.

## Check

1. Run `sh .claude/scripts/html-check.sh <file>` and fix each line it prints. `H1` means the page loads something from the network, `H2` to `H4` mean a missing head tag, and `H5` means the file is over 2 MB.
2. When `sh .claude/scripts/browser-mcp-check.sh` passes and the `mcp__chrome-devtools__*` tools are in your tool list, open the page and look at it 1280 and 390 pixels wide. Fix any text that overflows or any table that breaks the layout.

## Where

1. Save the page where the user says.
2. Otherwise put it in the folder `sh .claude/scripts/pages-config.sh . dir` prints, and never inside `.claude/`, which every upgrade replaces.
3. Give the user the path. Commit the page only when the user asks.

## Gotchas

- `Be Vietnam Pro` shows only where it is installed. The font stack falls back to the system font, so leave room in every column for a slightly wider face. A page from `md-page.sh` embeds Nunito Sans, so it looks the same on every machine.
- `md-page.sh` refuses an output path inside `.claude/`. Pick the folder as Where says before running it.
- A page over 2 MB fails `H5`. Draw a chart as SVG with the values in it, and never embed a screenshot or a data dump.
- A link in `a href` to another site is allowed, and a `script`, `link`, `img`, or `iframe` that loads from one is not.
