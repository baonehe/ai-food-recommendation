---
paths: "**/*.md"
---

# Component vocabulary

Created: 2026-08-12 · Updated: 2026-11-04

The closed set of components artifacts may use. Each is a native Markdown construct, with **no custom HTML in any of them**.

## Governing principle

**Component → Semantic Token → Visual Style.** A component never specifies colour. It declares what it *is*; the theme decides what it looks like. A new component that seems to need different treatment must first prove the existing semantics don't already cover it.

## The fourteen components

| Component | Syntax | Semantic |
| --- | --- | --- |
| Document Status | `> [!SUCCESS] Approved` immediately under the H1 | see mapping below |
| Quick Summary | `> [!SUMMARY]` | `summary` |
| Note | `> [!NOTE]` | `note` |
| Tip | `> [!TIP]` | `tip` |
| Question | `> [!QUESTION]-` (collapsible) | `question` |
| Example | `> [!EXAMPLE]` wrapping a fenced code block | `example` |
| Quote | `> [!QUOTE]`, verbatim and uninterpreted | `quote` |
| Warning | `> [!WARNING]` | `warning` |
| Risk | `> [!DANGER]` + a `Status / Owner / Impact` table + a `**Decision**` line | `danger` |
| Decision Required | `> [!TODO]` + an `Owner / Deadline / Blocks` table | `todo` |
| Comparison | a plain table | none |
| Checklist | `- [ ]` task list | none |
| Flow / Diagram | a ` ```mermaid ` block | none |
| Status mark | The status word in a table cell, declared once at the end of the file as `*[Bị chặn]: status-blocked` | `status`, `status-approval`, `status-blocked` |

`Question` and `Decision Required` are not severity variants of one thing. A Question is open and blocks nobody. A Decision Required has an owner, a deadline, and something waiting on it. Conflating them loses the one fact a reader most needs: what is stuck, and who is holding it.

## Semantics and tiers

Ten semantics. The **alias** column lists names MPE also accepts; they resolve to the same semantic and the same colour. **Write the semantic name, never an alias.** Otherwise two documents saying the same thing render identically but read as different types.

| Semantic | Alias | Tier |
| --- | --- | --- |
| `summary` | `abstract` `tldr` | neutral |
| `note` | `info` | neutral |
| `tip` | `hint` `important` | neutral |
| `question` | `faq` `help` | neutral |
| `example` | none | neutral |
| `quote` | `cite` | neutral |
| `todo` | none | neutral |
| `success` | `check` `done` | **signal** |
| `warning` | `caution` `attention` | **signal** |
| `danger` | `error` `bug` | **signal** |

Signal is reserved for semantics that demand action. A neutral callout is a grey block with a deep blue title, and its semantic colour sits only in its icon. A signal callout has no block, and its title carries the colour. Hex values live in `style.less`. This file deliberately does not repeat them.

## Five authoring rules

| # | Rule | Why |
| --- | --- | --- |
| 1 | One paragraph, one line, never hand-wrap | MPE sets `breakOnSingleNewLine: true`, so every soft line break becomes a real `<br>` and visibly chops the paragraph |
| 2 | No inline HTML | markdownlint MD033 |
| 3 | Tables use one consistent delimiter style (`\| --- \|`) | MD060 |
| 4 | A fenced code block inside a callout needs a blank `>` line above **and** below the fence | MD031 |
| 5 | Two adjacent callouts need an empty `<!-- -->` between them | MD028 |

Rule 1 is the most often broken and the hardest to see: the source looks tidy, the output is broken.

`baozi.markdownlint.jsonc` beside this file is the markdownlint config for these rules. It turns MD013 off because of rule 1 and sets MD060 to the `compact` style of rule 3. It allows the `HARD-GATE`, `Good`, and `Bad` tags that adopted skills use as prompt structure, and allows a repeated heading under different parents. `.claude/scripts/markdownlint-check.sh` lints a file with it when `markdownlint-cli2` is installed.

## Document Status mapping

| Status value | Semantic |
| --- | --- |
| Draft · In progress · Pending | `note` |
| Agreed · Approved · Complete · Pass · Cleared · Merged | `success` |
| Findings open | `warning` |
| Fail | `danger` |
| Superseded · Not applicable · Recorded | `quote` |

## Status mark

A callout is a block, so it cannot sit in a table cell. A status column needs an inline mark, which is why this is a component and not a callout.

Each document declares its own statuses at the end of the file, one abbreviation definition each. The definition's value is the group, and the theme draws each group.

| Group | Looks like | Use for |
| --- | --- | --- |
| `status-blocked` | Bold word after a red dot | Something is missing that someone else must supply |
| `status-approval` | Bold word after a yellow dot | Someone must agree before the work goes on |
| `status` | Bold word, with the dot's space left empty | Every other status |

```markdown
| A3. Career | !337 | Bị chặn | A-16 cần company |

Chấm màu đánh dấu mục cần xử lý.

Bị chặn
: Staging thiếu dữ liệu hoặc cấu hình, cần người khác bổ sung

*[Bị chặn]: status-blocked
*[Đã test]: status
```

1. Write a status as words in sentence case, with no emoji, no icon, and no closing full stop.
2. Use at most the two dot groups in one document. Ask the writer before a third status gets a dot.
3. Put one line under the table that says a dot marks an item that needs action, in the document's language.
4. Write the legend as a definition list, with the status as the term and its meaning as the definition.
5. A viewer without the abbreviation plugin, such as GitHub, shows the definitions as plain text and no dots. The words still read correctly.

## Mermaid rule

Mermaid measures text **before** laying out geometry. Anything applied via CSS that affects size, such as `font-size`, `padding`, and `border`, runs after layout is fixed, and either overlaps neighbouring geometry or is clipped away inside a `foreignObject`.

| To change | Edit |
| --- | --- |
| Node fill, border, line, text colour | `config.js` → `themeVariables` |
| Font size | `config.js` → `themeVariables.fontSize` |
| Corner radius, edge-label text colour | `style.less` |

CSS may only touch `color`, `fill`, `stroke`, `rx`/`ry`, and `border-radius`. Never anything that affects size.

## Static SVG rendering (optional)

The Mermaid rule above governs the live ` ```mermaid ` preview MPE renders inside VS Code. A second, optional path exists for two things that preview can't do. One is composable "look" styles that are outside Mermaid.js's own renderer, including icons in `architecture-beta` and `mindmap` diagrams. The other is a portable static file for contexts where MPE isn't rendering at all (GitHub, an exported doc, a shared screenshot).

This path renders through the `agentic-mermaid` CLI, a different rendering engine than MPE's bundled Mermaid.js, invoked only on request, never live. It is not installed by `install.sh` and never gates any command. `sh .claude/scripts/agentic-mermaid-render.sh <input.mmd> <output.svg>` runs it. It renders with this theme's own palette and no named look, because the `architectural-plan` look upper-cases every label and turns `z.string()` into `Z.STRING()`, and it applies the CLI's strict SVG security policy. The palette is committed at `.claude/scripts/agentic-mermaid-style.json`, the static-render counterpart to `mermaid.js` above.

The ` ```mermaid ` fence stays the one thing anyone hand-edits; a rendered SVG is always derived from it, placed as a sibling file, never the other way around.
