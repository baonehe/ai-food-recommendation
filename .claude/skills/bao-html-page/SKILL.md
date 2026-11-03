---
name: bao-html-page
description: Write one self-contained HTML page from scratch for people to read in a browser, such as an explainer with diagrams, a status or incident report, a comparison of options, or a small editor that ends with a copy button. Use when the user wants an HTML page, a visual report, or something to open or share in a browser that no Markdown file holds yet. Not for an HTML copy of a Markdown file, which is bao-convert-to-html, or a Markdown document, which is bao-docs.
---

# HTML page

Writes one HTML file that opens offline in any browser. The page loads nothing from the network, and its stylesheet is `assets/page.css`, the one `/b-review` uses for its review page. Its colors come from the theme's `style.less`, so a page looks like the rest of the project's documents.

## Before writing

1. Name the reader and what they do once they have read the page. When that takes more than one sentence, ask the user before drawing anything.
2. List the sources the page draws on, such as files, command output, and numbers. Every fact on the page comes from one of them.
3. When a fact belongs in `knowledge-base/`, have it written there as Markdown first, through `/b-knowledge`. The page shows the fact and never owns it.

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

1. Copy `assets/page.css` whole into one `style` element. Write no second stylesheet and no `@import`.
2. Keep text inside `.page`, which holds a readable column. Use `.page.wide` only for a board or a wide table.
3. Every color carries a word next to it, because a reader may not tell the colors apart. Add a `.legend` when a color encodes something.
4. A table holds rows of the same kind of thing. Put a table that may be wider than a phone in a `.scroll` element.
5. Take a color from the stylesheet's variables, such as `rgb(var(--ds-danger))`, and write no hex value of your own.

## Diagrams

1. Draw each diagram as inline SVG with a `viewBox`, `role="img"`, and an `aria-label` that says what it shows.
2. Label each value in the drawing. Color only the point the reader must notice, and draw the rest in `--ds-ink-soft` or `--ds-border-strong`.
3. Put the SVG in a `figure` and add a one-line `figcaption` that says what to notice.
4. For architecture work, name the before and after shapes explicitly. An inline SVG can show a cross-section of layers, interface size against implementation size, or a collapsed call graph. Draw the shape in SVG with labels and a one-line caption explaining what changed.
5. Mermaid is unavailable, because the page loads nothing from the network. Draw the shape in SVG.

## Editors

An editor is a page the user changes and then hands back, such as a board that ranks items or a form that fills a template.

1. One primary button copies the result as Markdown, JSON, or a prompt the next Claude step reads. Name the format on the button.
2. Copy with `navigator.clipboard`. When it is missing or rejects, select the text inside a `textarea` and tell the user to copy it by hand, because a page opened from disk may have no clipboard.
3. Add a Reset button that returns every control to its starting value.
4. The page saves nothing to disk and calls no server. Its state lives in the page until the user copies it.

## Check

1. Run `sh .claude/scripts/html-check.sh <file>` and fix each line it prints. `H1` means the page loads something from the network, `H2` to `H4` mean a missing head tag, and `H5` means the file is over 2 MB.
2. When `browser-testing-with-devtools` or `webapp-testing` can open the page, look at it 1280 and 390 pixels wide. Fix any text that overflows or any table that breaks the layout.

## Where

1. Save the page where the user says.
2. Otherwise put it in the folder `sh .claude/scripts/pages-config.sh . dir` prints, and never inside `.claude/`, which every upgrade replaces.
3. Give the user the path. Commit the page only when the user asks.

## Gotchas

- A page opened from disk may have no `navigator.clipboard`, so the `textarea` fallback is part of the editor.
- `Be Vietnam Pro` shows only where it is installed. The font stack falls back to the system font, so leave room in every column for a slightly wider face.
- A page over 2 MB fails `H5`. Draw a chart as SVG with the values in it, and never embed a screenshot or a data dump.
- A link in `a href` to another site is allowed, and a `script`, `link`, `img`, or `iframe` that loads from one is not.
