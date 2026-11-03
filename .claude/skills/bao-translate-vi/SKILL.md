---
name: bao-translate-vi
description: Use only when the user asks to translate a Markdown file into Vietnamese, usually as /bao-translate-vi followed by the file path. Writes the translation to a sibling file with .vi before the extension, such as guide.vi.md, and never edits the source file. Not for writing a document from scratch, which is /b-docs.
---

# Translate Markdown into Vietnamese

## Input

The file to translate is `$ARGUMENTS`. If it is empty, or is not a `.md` file, ask the user which Markdown file to translate and stop.

## Output

Write the translation to a sibling file with `.vi` before the extension. `docs/guide.md` becomes `docs/guide.vi.md`. Never change the source file.

If the target already exists, read it, tell the user what it holds, and ask before overwriting it.

## Steps

1. Read the whole source file before translating any part of it.
2. Translate it section by section, following the rules and the glossary below.
3. Write the target file.
4. Compare the target with the source against the checklist at the end of this file. Fix every miss before reporting.
5. Report the target path and any term you translated that the glossary does not cover, so the user can add it.

## What stays in English

| Element | Rule |
| --- | --- |
| Fenced code blocks | Copy unchanged, comments included |
| Inline code | Copy unchanged |
| Mermaid diagrams | Copy unchanged, node labels included |
| Commands and slash commands | `/b-plan` stays `/b-plan` |
| File names and paths | `.claude/commands/b-plan.md` stays as written |
| URLs and link targets | Translate the link text only. `[Lệnh slash](commands.md)` keeps `commands.md` |
| Frontmatter keys | Translate a value only if it is prose a person reads |
| Callout labels | `> [!NOTE]` stays `> [!NOTE]`. Translate the text after the label |
| Heading anchors | When the source links to its own heading, update the anchor to the translated heading's slug |

## Markdown structure

Keep every heading level, list, table, callout, and blank line where the source has it. The target must render with the same shape as the source.

Keep each paragraph on one line, as `.claude/rules/components.md` rule 1 requires.

The writing check hook runs on the target file too. Write no em dash, no en dash, no spaced hyphen used as a dash, and no curly quote, even where the source has one. Split the sentence or use a comma instead.

## Style

- Address the reader as "bạn".
- Use "chúng tôi" for "we" and "tôi" for "I".
- Write the way a Vietnamese engineer explains something to a colleague. Avoid the stiff register ("Quý vị", "nghiệp vụ") and the casual one ("nha", "mày").
- Keep sentences short. When an English sentence carries two ideas, split it into two Vietnamese sentences.
- Translate the meaning, not the word order.

## Glossary

Each term has one rendering. Use it every time, so one thing never appears under two names in the same file.

| English | Vietnamese |
| --- | --- |
| agent | tác nhân |
| subagent | tác nhân con |
| memory | bộ nhớ |
| environment variable | biến môi trường |
| repository | repo |
| slash command | lệnh slash |
| skill | skill |
| hook | hook |
| plugin | plugin |
| checkpoint | checkpoint |
| prompt | prompt |
| workflow | workflow |
| template | template |
| dependency | dependency |
| release | release |
| commit, branch, merge | commit, branch, merge |
| pull request, PR | pull request, PR |
| issue | issue |
| API, CLI, CI/CD, MCP | API, CLI, CI/CD, MCP |

A term the glossary does not list follows the same test. Keep it in English if a Vietnamese developer reads it in English every day. Translate it if a plain Vietnamese word exists and the English one adds nothing.

## Checklist

- [ ] Every fenced block, inline code span, and Mermaid diagram matches the source byte for byte
- [ ] Every link target, path, and URL matches the source
- [ ] Every heading, list, table, and callout from the source is present, in the same order
- [ ] Every glossary term uses its one rendering
- [ ] No em dash, en dash, or curly quote in the target
- [ ] The source file is unchanged

Adapted from `vi/TRANSLATION_NOTES.md` in luongnv89's claude-howto (MIT License, © 2024 luongnv89).
