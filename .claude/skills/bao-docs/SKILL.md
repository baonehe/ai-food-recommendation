---
name: bao-docs
description: Write one project document, such as a flow, a report, an estimate, a how-to, or a reference page. Use when the user asks to write, draft, or document something as a Markdown doc, or runs /b-docs. Not for a requirement, which is /b-task, a knowledge-base entry, which is /b-knowledge, or restructuring a document that already exists.
---

# Write a document

A page is easy to read when it has one type, puts what the reader needs first, and keeps each table cell and paragraph short. The types and the limits live in `.claude/rules/markdown.md`. This file is the procedure.

## 1. Ask

Ask one question, unless the request already answers it. Who reads this, and what must they be able to do once they have read it?

## 2. Pick the type

Match the answer against the "Use when the reader needs to" column of the Document types table in `.claude/rules/markdown.md`. Say which type you picked and why, in one sentence. The user may override it.

| The answer points at | Do this instead of writing |
| --- | --- |
| Two types, such as a flow plus its setup steps | Propose two files that link to each other, then write them one run at a time |
| A new requirement | Stop and point at `/b-task` |
| A decision, a module, or another fact the knowledge base owns | Stop and point at `/b-knowledge` |
| A file that already exists | Say this skill writes new documents only, and stop |

## 3. Pick the path

1. Look in `docs/` and `knowledge-base/` for a folder that already holds this type, such as `docs/flows/`, and use it.
2. Otherwise use the default for the type.

   | Type | Default folder |
   | --- | --- |
   | How-to | `docs/guides/` |
   | Reference | `docs/reference/` |
   | Flow | `docs/flows/` |
   | Report | `docs/reports/` |
   | Estimate | `docs/estimates/` |

3. Name the file after the title in kebab case. Add the date to a report or an estimate, such as `ux-audit-2026-10-14.md`.
4. Show the path and wait for a yes. If the file exists, stop. Never overwrite it, and never write inside `.claude/`.

## 4. Write

1. Copy `.claude/templates/docs/<type>.md` to the path. Replace `{{NAME}}` with the title and `{{DATE}}` with today's date.
2. Read the sources before writing a line: the code a flow walks through, the data a report measures, the tickets an estimate covers. Quote paths, commands, and numbers exactly as they appear.
3. Fill each section the way the comment above it asks, then delete the comment. Delete a section that has nothing to say, except Related.
4. Put each point you could not confirm in its own `> [!QUESTION]-` callout, naming what you checked. Never guess a number, a path, or a behavior.
5. Follow `.claude/rules/writing.md` and `.claude/rules/components.md`. The writing hook checks each save.
6. Write a status column as the Status mark component in `.claude/rules/components.md`: words only, and at most two dot groups.

## 5. Test with a fresh reader

A reader who was not in this session finds the gaps the writer cannot see. This step needs the Agent tool. Without it, skip the step and say so in the report.

1. Write 5 to 10 questions the reader from step 1 would bring to this page, in their words, such as "Which command resets a password?".
2. Dispatch one subagent with the Agent tool. Give it the file's path and the questions, and nothing from this session. Ask it to answer each question from the page alone, quote the line each answer comes from, and list anything ambiguous, assumed, or contradictory.
3. Check each answer against the sources from step 4. A wrong answer, a missing answer, or a listed ambiguity is a gap in the page. Fix the section that caused it.
4. Dispatch a new subagent with the same questions after each fix. Stop when every answer is right, or after three rounds. A gap still open then goes into a `> [!QUESTION]-` callout.

## 6. Check the layout

```sh
sh .claude/scripts/layout-check.sh <file>
```

Fix each finding, or keep it and give the reason in your report.

| Id | Usual fix |
| --- | --- |
| L1 | Leave a phrase in the cell and move the detail into a `###` section under the table |
| L2 | Split the paragraph where its second idea starts |
| L3 | Move the paths or names into a table or a list |
| L4 | Turn routine callouts back into sentences. Keep a callout for what the reader must not miss |
| L5 | Write the conclusion into a `[!SUMMARY]` under the title |
| L6 | Restore the skipped level, or turn the deep heading into a bold lead-in |
| L7 | Add `## Related` with the pages a reader goes to next |
| L8 | Join the lines into one |

Run it again until it exits 0, or until every remaining finding is one you keep on purpose.

## 7. Check the rendered page

This step needs crossnote and Chrome DevTools MCP. Check for both first:

```sh
sh .claude/scripts/html-export-check.sh
sh .claude/scripts/browser-mcp-check.sh
```

If either exits nonzero, or the `mcp__chrome-devtools__*` tools are not in your tool list, skip this step and say so in the report. Never install anything for it.

1. Render into a new temporary folder, never beside the source:

   ```sh
   out=$(mktemp -d)
   node .claude/skills/bao-convert-to-html/scripts/convert.cjs <file> --out "$out/page.html" --plain
   ```

2. Open `file://$out/page.html` with `mcp__chrome-devtools__new_page`, and take a full-page screenshot with `mcp__chrome-devtools__take_screenshot`.
3. Look for what only shows once rendered.

   | Look for | Fix |
   | --- | --- |
   | Mermaid labels that overlap or are cut off | Shorten the labels, or split the diagram |
   | A table wider than the page | Move a column's detail into a `###` section, or split the table |
   | Callouts stacked with no text between them | Turn all but one back into prose |
   | A full screen of text with no heading | Add a heading, or split the section |

4. Fix, render again, and look again. Delete `$out` when done.

## Report

```text
✓ docs/flows/password-reset.md (Flow)
  reader test: 8 questions, 2 gaps fixed in round 1, clean in round 2
  layout-check.sh: clean
  rendered check: done, one table split
  open questions: 2, each in a [!QUESTION]- callout
```

Name every check you skipped and why.

## Rules

- One document per run. A split becomes a second run.
- Never overwrite a file, and never write inside `.claude/`.
- Write in English. `/bao-translate-vi` makes a Vietnamese copy.
