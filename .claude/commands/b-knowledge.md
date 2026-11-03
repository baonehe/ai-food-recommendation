---
name: b-knowledge
description: Fill or update the knowledge base from the code first, asking the user only what the code cannot say
argument-hint: "[section] [name...]"
---

# `/b-knowledge [section] [name...]`

Fills `knowledge-base/`. With no argument, or with `required`, it fills every required page that is not filled yet, in one run. You write what the code and the project's own docs prove, with their source. The user is the author of what they cannot prove, and corrects the rest.

## Steps

1. Run `sh .claude/scripts/kb-drift.sh .` and list its stale pages before editing. Scan non-task Markdown pages under `knowledge-base/` for pages that no other page links to by relative path or name; list each orphan as a navigation candidate, not as a deletion. Then run `sh .claude/scripts/kb-resolve.sh . <args>` to get the target path(s), passing `required` when the user gave no argument. It creates any of them that do not exist yet from their template. If it exits non-zero, show its message and stop. If `required` prints nothing, every required page is already filled. Say so, end with `→ Next: /b-task`, and stop.
2. Read each target file to see which headings are still unanswered. A level-two section whose heading the file's template lists under `retired:` in `.claude/templates/knowledge-base-skeleton/<rel>` holds an answer the project gave to an older template.
3. **Gather facts first, for every target file, before asking anything.** Read the code and what the project already wrote down: directory layout, package manifests and lockfiles, config files, CI files, scripts, the root `CLAUDE.md` or `README`, and `docs/`. Sort each unanswered heading into one of two kinds:
   - **Evidenced.** A file answers it, such as the stack, the test command, how the app starts, or the folder layout. Write the answer into the file now, with a ``Source: `path` `` line or a pointer to the doc that says it. Do not ask about it.
   - **Needs the user.** Only a person knows it: which part of the work is ours, whether we have production access, a business rule, why something was chosen. Do not write these yet.

   Bound the reading in a large codebase. For each area, start from its entry files and follow each call one level down. Stop at an external boundary such as a database, an HTTP call, or a queue, after 3 files in a row that add nothing new, or at 15 files for one area. List the files left unread in a `<!-- deferred: path, path -->` comment under the heading they would have answered, so the next run starts there.
4. **Ask once.** Send one message that holds, for all target files at once:
   - every Needs-the-user heading, grouped by file and written in the format of `.claude/rules/autonomy.md`, each with your best guess from the evidence on its `➡️` line, so the user can answer with "ok" or a correction
   - one line per Evidenced heading you wrote, naming its source, so the user can correct any of them in the same reply
   - every retired section still in a target file. Use its answers as evidence for the current headings first. For what no current heading takes, propose where it belongs, such as a `domain/` page, or deleting it
   - when `ARCHITECTURE.md` is a target and archify is installed, one line offering to draw its picture in step 6, which takes a few minutes. "ok" means yes

   Wait for that one reply. Ask again only about an answer that is still unclear, and batch those questions too.
5. Write the answers into the files under the matching headings. Keep the headings; replace only the guidance comments. Apply every correction the user gave to an Evidenced heading. Move or delete each retired section as the user chose. Never delete one before its answers have a home or the user said to drop them.
6. **Draw the picture.** Only when `ARCHITECTURE.md` is a target and its `## How the parts connect` section is empty, or the user asked to redraw it. Do it after step 5, so every box matches a row of the layers and systems tables.
   - Look for archify the way `bao-archify` does: a `skills/archify/` folder holding `SKILL.md` in the project's `.claude/` or `~/.claude/`, and `node` on the PATH. Never install it.
   - If archify is there and the user did not decline in step 4, dispatch `bao-archify` with this request: draw an architecture diagram of the layers and the systems in `knowledge-base/ARCHITECTURE.md`, names and arrows only, one box per table row. Export it as an SVG to `knowledge-base/diagrams/architecture.svg`, and keep the JSON it rendered from at `knowledge-base/diagrams/architecture.json`.
   - Under the heading, write `![Architecture](diagrams/architecture.svg)`, then one line saying it was drawn from `diagrams/architecture.json` with archify, and that `/b-knowledge architecture` redraws it.
   - If archify is missing, the user declined, or the agent could not export the SVG, write a Mermaid `flowchart` of the same boxes in a fenced block instead. Say in the report that it is a stand-in, and why.
7. When every heading in a file has an answer, delete the `<!-- kb:unfilled -->` line from it. Not before. `kb-status.sh` still reports a required file as unfilled while any skeleton heading in it is blank or holds only the template's own placeholder text. A heading whose template carries `<!-- kb:optional -->`, such as Review triggers in `CONVENTIONS.md`, may stay empty.
8. Run `sh .claude/scripts/kb-dashboard.sh .`.
9. Report progress and name what is still unfilled, using `sh .claude/scripts/kb-status.sh .`. Once every required file is filled, inspect committed pre-commit configuration and the `Module boundary check:` line in `CONVENTIONS.md`. When neither exists, end with `→ Next: /b-guardrails`; `operations/commands.md` and `ARCHITECTURE.md` now hold the inputs it needs. Otherwise end with `→ Next: /b-task`. This is the point where `/b-task`'s gate opens.

## Rules

- **Never invent content.** If the user does not know an answer, leave the heading with a `<!-- unknown: ... -->` comment and keep the file unfilled. A blank is honest; a guess becomes a wrong instruction to a future agent. A guess offered in step 4 is a question, not content, until the user confirms it.
- **"There is none" is an answer. "I don't know" is not.** These look alike in conversation and are opposites here. If the project has no pagination, no soft delete, no deploy pipeline, write that down as prose and treat the heading as answered. For example: `None. The API returns whole collections.` That sentence tells a future agent to stop looking, which an empty section does not. Only genuine ignorance keeps a file unfilled, and it needs a name attached: who would know.
- **Never copy the client's documentation.** If `docs/`, a README, or a wiki already answers a heading, write a pointer to it and record only what it is missing or gets wrong.
- Do not remove the `kb:unfilled` marker while any heading is unanswered.
- Write what the code cannot say. Skip what the code says clearly.
- A word that means something specific in this project, met while filling any page, gets a row in `GLOSSARY.md`, created with `sh .claude/scripts/kb-resolve.sh . glossary`. Its meaning only, never how it is built or why it was chosen.
- **A rule row on a module or domain page names where it holds.** Read the code for the function that rejects a violation and the test that fails when the rule breaks, and write them under **Enforced at** and **Test**, or `none`. A location you could not find is a question for step 4, never a guess. When every row on a page has been checked against the code, set its `Verified against code:` line to today's date and the output of `git rev-parse --short HEAD`, such as `Verified against code: 2026-10-15 at a1b2c3d`.
- **Point at the code, never copy it.** Where a heading asks where something lives, such as the schema, the error-code list, or the pinned versions, answer with a ``Source: `path` `` line, the path from the project root, and nothing else. A copied list goes stale the first time a teammate changes the code without opening this file; a pointer stays right, and `/b-ship` reports the day its file moves.
- Never run archify in the main session. `bao-archify` does, in its own context.
- Never write inside `.claude/`.

## Review triggers in `CONVENTIONS.md`

`/b-review` selects a review domain only when a changed path or line matches its triggers. The built-in ones are in `.claude/skills/requesting-code-review/review-domains/registry.md` and know common folder names, not every stack. Whenever `CONVENTIONS.md` is a target, find these in the code during step 3:

| Fact | Domain it feeds |
| --- | --- |
| The folder migrations live in, such as `db/migrate/` or `alembic/versions/` | `data` |
| The file extensions of UI templates, such as `.blade.php`, `.cshtml`, or `.jsp`, and UI code outside `/components/` | `accessibility` |
| How the code calls an HTTP client and the ORM, such as `httpx.get(`, `client.Do(`, or `findMany(` | `performance` |
| How a route or handler is declared, such as `@Put(`, `@PutMapping`, or `http.ResponseWriter` | `security`, `api` |
| Where scripts live when they have no `.sh` extension, such as `bin/` | `scripts` |

Propose one row for each fact that no built-in trigger already matches, in the step 4 message, for the user to confirm. If every fact is already matched, leave the table empty and say so. An empty table means the built-in triggers alone.

## When the project does not have that section

A project with no database, no HTTP API or no Docker should not carry files it can never fill.

This is for a **whole file** with nothing to say. A single heading that does not apply is not this case. Write `None.` and the reason under that heading, per the rules above, and the file still counts as filled. `api/common/conventions.md` on an API that returns whole collections still answers its pagination headings with `None.`. It is a filled file, not an absent section.

When the user says a whole file does not apply:

1. Replace its body with `<!-- kb:n-a -->` and one line saying why.
2. Do not delete the file. The next `/b-knowledge` on that section would put it back.

It then shows as `[-]` on the dashboard: neither pending nor pretending to be done.

This applies to `week1` and `later` files only. The six required files apply to every software project, and `kb-status.sh --gate` does not honour the marker there. If the user wants to mark one of those not applicable, say that it will not unblock `/b-task`, and ask what the honest answer is instead. An API with no authentication at all is a fact worth writing down, not an absent section.

## Examples

    /b-knowledge
    /b-knowledge required
    /b-knowledge scope
    /b-knowledge architecture
    /b-knowledge conventions
    /b-knowledge testing
    /b-knowledge glossary
    /b-knowledge module auth
    /b-knowledge domain order-management
    /b-knowledge api common
    /b-knowledge api order cancel-order
    /b-knowledge decision use-postgres
    /b-knowledge troubleshooting migration-lock-timeout
    /b-knowledge feature search

## Output shape

    ✓ SCOPE.md, CONVENTIONS.md, TESTING.md, operations/setup.md, operations/commands.md filled
    ✓ ARCHITECTURE.md picture: knowledge-base/diagrams/architecture.svg, drawn with archify
    ⏸ ARCHITECTURE.md, 1 heading unanswered. The tech lead knows why Redis was chosen

    Required files: 5/6

    → Next: /b-knowledge required
