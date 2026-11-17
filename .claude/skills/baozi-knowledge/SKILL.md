---
name: baozi-knowledge
description: Fill or update the knowledge base from the code first, asking the user only what the code cannot say
argument-hint: "[section] [name...]"
---

# `/baozi-knowledge [section] [name...]`

Fills `knowledge-base/`. With no argument, or with `required`, it fills every required page not yet filled, in one run. You write what the code and the project's own docs prove, with their source. The user writes what only they know, and corrects the rest.

## Steps

1. Run `sh .claude/scripts/kb-drift.sh .` and list its stale pages. Scan non-task Markdown pages under `knowledge-base/` for pages no other page links to, and list each as a navigation candidate, not a deletion. Then run `sh .claude/scripts/kb-resolve.sh . <args>`, passing `required` when the user gave no argument. It prints the target paths and creates any missing one from its template. On a non-zero exit, show its message and stop. When `required` prints nothing, every required page is filled: say so and end with `→ Next: /baozi-task`.
2. Read each target file for its unanswered headings. A level-two section that the file's template lists under `retired:` in `.claude/templates/knowledge-base-skeleton/<rel>` holds an answer to an older template.
3. **Gather facts before asking anything.** Read the directory layout, package manifests and lockfiles, config and CI files, scripts, the root `CLAUDE.md` or `README`, and `docs/`. Sort each unanswered heading:
   - **Evidenced.** A file answers it, such as the stack, the test command, how the app starts, or the folder layout. Write the answer now with a ``Source: `path` `` line or a pointer to the doc. Do not ask about it.
   - **Needs the user.** Only a person knows it: which part of the work is ours, production access, a business rule, why something was chosen. Do not write it yet.

   In a large codebase, start each area from its entry files and follow each call one level down. Stop at an external boundary such as a database, an HTTP call, or a queue, after 3 files in a row that add nothing, or at 15 files for one area. List the files left unread in a `<!-- deferred: path, path -->` comment under the heading they would answer, so the next run starts there.

   When `CONVENTIONS.md` is a target, also find the facts its Review triggers comment lists.
4. **Ask once.** Send one message that holds, for all target files:
   - every Needs-the-user heading, grouped by file, in the format of `.claude/rules/autonomy.md`, with your best guess from the evidence on its `➡️` line
   - one line per Evidenced heading you wrote, naming its source, so the user can correct it in the same reply
   - each retired section still in a target file. Use its answers for the current headings first, and propose a home for the rest, such as a `domain/` page, or deleting it
   - one proposed Review triggers row per fact from step 3 that no built-in trigger matches
   - when `ARCHITECTURE.md` is a target and archify is installed, an offer to draw its picture in step 6, which takes a few minutes. "ok" means yes

   Wait for the reply. Ask again only about an answer still unclear, and batch those too.

   A target file whose headings carry `<!-- kb:round <id> -->`, such as `WORKFLOW.md`, stays out of that message. Ask it after the reply, one message per round id in the template's order, holding only that round's unanswered headings. The question ids in each guidance comment, such as `B3`, go in each question title. Write a round's answers before you ask the next round, so a stopped session keeps them. Keep the `kb:round` lines when you replace a guidance comment.
5. Write the answers under the matching headings, replacing only the guidance comments. Apply every correction to an Evidenced heading. Move or delete each retired section as the user chose, never before its answers have a home or the user said to drop them.

   In `WORKFLOW.md`, a default table the user keeps is copied out of its comment under the heading, with the rows they changed. After its last round, compare the answer under `## What an agent never does alone` with the `allow`, `ask`, and `deny` lists in `.claude/settings.local.json` and `.claude/settings.json`. Report each action it forbids that an `allow` rule lets run without asking. Never edit a settings file.
6. **Draw the picture**, only when `ARCHITECTURE.md` is a target and its `## How the parts connect` section is empty, or the user asked to redraw it. archify is installed when a `skills/archify/` folder holding `SKILL.md` is in the project's `.claude/` or `~/.claude/`, and `node` is on the PATH. Never install it.
   - Unless the user declined, dispatch `baozi-archify`: draw the layers and systems of `knowledge-base/ARCHITECTURE.md`, names and arrows only, one box per table row, as an SVG at `knowledge-base/diagrams/architecture.svg` with its JSON at `knowledge-base/diagrams/architecture.json`. Under the heading write `![Architecture](diagrams/architecture.svg)` and one line saying `/baozi-knowledge architecture` redraws it from that JSON.
   - When archify is missing, the user declined, or no SVG came back, write a Mermaid `flowchart` of the same boxes instead, and say in the report that it is a stand-in, and why.
7. When every heading in a file has an answer, delete its `<!-- kb:unfilled -->` line. `kb-status.sh` reports a required file as unfilled while a skeleton heading is blank or holds only template placeholder text. A heading marked `<!-- kb:optional -->`, such as Review triggers, may stay empty.
8. Run `sh .claude/scripts/kb-dashboard.sh .`.
9. Report progress and what is still unfilled, using `sh .claude/scripts/kb-status.sh .`. Once every required file is filled, look for committed pre-commit configuration and the `Module boundary check:` line in `CONVENTIONS.md`. When neither exists, end with `→ Next: /baozi-guardrails`, which takes its inputs from `operations/commands.md` and `ARCHITECTURE.md`. Otherwise end with `→ Next: /baozi-task`, which checks the pages its request needs.

## Rules

- **Never invent content.** When the user does not know an answer, leave a `<!-- unknown: ... -->` comment naming who would know, and keep the file unfilled. A guess becomes a wrong instruction to a future agent. A guess in step 4 is a question until the user confirms it.
- **"There is none" is an answer. "I don't know" is not.** No pagination, no soft delete, no deploy pipeline is written down as prose, such as `None. The API returns whole collections.`, and the heading counts as answered. That sentence tells a future agent to stop looking.
- **Point, never copy.** When the client's docs or the code already answer a heading, write a ``Source: `path` `` line or a link, and record only what the source is missing or gets wrong. A copied list goes stale the first time someone changes the code, and `/baozi-handover` reports the day a pointed-at file moves.
- Write what the code cannot say. Skip what the code says clearly.
- A word with a specific meaning in this project gets a row in `GLOSSARY.md`, created with `sh .claude/scripts/kb-resolve.sh . glossary`. Its meaning only, never how it is built or why.
- **A rule row on a module or domain page names where it holds.** Find the function that rejects a violation and the test that fails when the rule breaks, and write them under **Enforced at** and **Test**, or `none`. A location you could not find is a question for step 4. When every row on a page is checked against the code, set its `Verified against code:` line to today's date and `git rev-parse --short HEAD`, such as `Verified against code: 2026-10-15 at a1b2c3d`.
- Never run archify in the main session. `baozi-archify` does, in its own context.

## When a whole file does not apply

A project with no database, no HTTP API, or no Docker should not carry files it can never fill. A single heading that does not apply is different: write `None.` and the reason under it, and the file still counts as filled.

When the user says a whole `week1` or `later` file does not apply, replace its body with `<!-- kb:n-a -->` and one line saying why. Keep the file, since the next `/baozi-knowledge` on that section would recreate it. The dashboard then shows it as `[-]`.

`kb-status.sh --gate` blocks on a file marked not applicable only when the caller names it with `--needs <kb-relative-file>`. Other unfilled required pages only warn. When a task needs a page marked not applicable, ask for the fact the task needs and fill that page. An API with no authentication is a fact to write down.

## Examples

    /baozi-knowledge
    /baozi-knowledge conventions
    /baozi-knowledge workflow
    /baozi-knowledge module auth
    /baozi-knowledge api order cancel-order
    /baozi-knowledge decision use-postgres

## Output shape

    ✓ SCOPE.md, CONVENTIONS.md, TESTING.md, operations/setup.md, operations/commands.md filled
    ✓ ARCHITECTURE.md picture: knowledge-base/diagrams/architecture.svg, drawn with archify
    ⏸ ARCHITECTURE.md, 1 heading unanswered. The tech lead knows why Redis was chosen
    ⏸ WORKFLOW.md, round C unanswered. The tech lead knows who deploys to production

    Required files: 5/7

    → Next: /baozi-knowledge required
