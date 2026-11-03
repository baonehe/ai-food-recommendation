---
name: bao-diagram
description: Use when a Mermaid diagram needs icons (architecture-beta or mindmap only) or a polished, portable SVG outside Markdown Preview Enhanced's live preview. It renders through the optional agentic-mermaid CLI, styled to match this theme.
compatibility: Requires the agentic-mermaid CLI, as a global am or agentic-mermaid binary or a cached npx copy. install.sh does not install it.
---

# Diagram rendering with agentic-mermaid

## Overview

Markdown Preview Enhanced renders every ` ```mermaid ` fence live, in VS Code, with its own bundled Mermaid.js. That stays the one thing anyone hand-edits. See the Mermaid rule in `.claude/rules/components.md`.

`agentic-mermaid` is a separate, optional CLI that renders the same Mermaid source to a static SVG with a different, richer rendering engine. It supports composable "look" styles (geometry + ink) that Mermaid.js itself cannot produce, including icons in two diagram families. It never runs live and never touches the fence.

**Before using this skill**, check the CLI is reachable:

```sh
sh .claude/scripts/agentic-mermaid-check.sh
```

This only checks for a global `am`/`agentic-mermaid` binary or a cached `npx` copy. It is not installed by anything, and it never gates any command. If the check fails, tell the user rather than trying to install it yourself.

## When to use

- The diagram is `architecture-beta` or `mindmap` **and** needs icons. These are the only two families agentic-mermaid paints icons into.
- A polished, portable render is needed somewhere MPE won't render live: GitHub, an exported doc, a shared screenshot.

**Not for:** every other diagram, and never as a replacement for the live MPE preview. The fence stays the fact, and the SVG is always derived from it.

## The icon limitation

Only `architecture-beta` (`service id(icon-name)[Label]`) and `mindmap` (`::icon(name)`) actually paint icons. A flowchart's `icon:`/`img:` node metadata round-trips losslessly through agentic-mermaid but is never painted. Don't reach for this skill to add icons to a flowchart.

## Workflow

1. Confirm the CLI: `sh .claude/scripts/agentic-mermaid-check.sh`. Stop and tell the user if it fails.
2. Save the fence's Mermaid source to a standalone `.mmd` file (agentic-mermaid's `render-markdown` command cannot take a custom `--style`, so extraction is required, and `render` is the command that carries the theme).
3. Render it:

   ```sh
   sh .claude/scripts/agentic-mermaid-render.sh <input.mmd> <output.svg>
   ```

   This always renders SVG, styled with the `architectural-plan` look stacked on this repo's own palette (`.claude/templates/theme/agentic-mermaid-style.json`). No other style is available through this wrapper.
4. Place the SVG as a sibling of the doc it illustrates, in a plain `assets/` directory next to it: `<doc-dir>/assets/<doc-basename>.svg`, or `<doc-dir>/assets/<doc-basename>-<n>.svg` if the doc embeds more than one diagram. Create `assets/` if it doesn't exist yet.
5. Reference it with a standard markdown image link immediately below the fence it renders:

   ```markdown
   ![<short description>](assets/<doc-basename>.svg)
   ```

6. Delete the intermediate `.mmd` scratch file. It isn't a second source of truth, the fence is.

## Common rationalizations

| Rationalization | Reality |
| --- | --- |
| "I'll just point `render-markdown` at the doc" | It has no `--style` flag, so it renders unstyled. Extract to a `.mmd` file and use `render`. |
| "Icons will show up in my flowchart" | Flowchart never paints `icon:`/`img:` metadata, in any style. Only `architecture-beta` and `mindmap` do. |
| "I'll edit the SVG directly for a tweak" | The SVG is derived output. Edit the fence, re-render. |

## Verification

- [ ] `agentic-mermaid-check.sh` passed before rendering was attempted
- [ ] The fence in the `.md` file is unchanged and stayed the only hand-edited source
- [ ] The SVG sits in a sibling `assets/` directory, named for the doc
- [ ] A markdown image link under the fence points at it
- [ ] No intermediate `.mmd` scratch file was left behind
