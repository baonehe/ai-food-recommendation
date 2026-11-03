---
name: b-onboard
description: Create or extend this project's knowledge-base skeleton
disable-model-invocation: true
---

# /b-onboard

Creates the `knowledge-base/` skeleton for this project, the six required files only. Every other page appears the first time `/b-knowledge` asks for it. Safe to re-run: it adds missing files, and changes an existing file only to follow its template, after the user says yes. That means adding a section the template gained, and renaming or removing a section the template retired.

## Steps

1. Run `sh .claude/scripts/scaffold.sh .` from the project root.
   - Each `~` line names a section a newer template has and the existing file lacks. Each `-` line names a section the template retired, and the heading that replaced it when there is one.
   - If there are any, list them grouped by file and ask once: "Update these files to the current templates? yes, or no". Say that a retired section with no answer is removed, one with answers is renamed to its replacement or kept, and new sections go at the end.
   - On an explicit yes, run `sh .claude/scripts/scaffold.sh . --retire-sections <rel>...` first, then `sh .claude/scripts/scaffold.sh . --add-sections <rel>...`, each with every listed file's path relative to `knowledge-base/`. On anything else, change nothing.
   - Each `!` line from `--retire-sections` is a retired section that still holds answers no current heading takes. It stays in the file until `/b-knowledge` moves or deletes it with the user.
2. Run `sh .claude/scripts/theme-install.sh --check`. If it exits non-zero, the visual theme for artifacts is missing or out of date on this machine. Offer to run `sh .claude/scripts/theme-install.sh`, and say what it changes. It writes a delimited managed block into the developer's own Markdown Preview Enhanced config, never into this project. Do not run it without the user agreeing.
3. Check whether the project has a `pages.yml` in its own `.claude/` folder.
   - When it does not, ask once where baoOS should write HTML pages such as review pages, and offer `docs`. Copy `.claude/templates/pages.yml` into the project's `.claude/` folder under the name `pages.yml`, with the answer as `dir`. Then run `sh .claude/scripts/pages-config.sh . dir`. On a non-zero exit, ask again.
   - When it does, skip the question.
4. When the Plane MCP tools are present, offer to create the project's `.claude/plane.yml` from `.claude/templates/plane.yml`. Ask for the project identifier and the user's explicit yes before writing this project-owned config. Run `sh .claude/scripts/plane-config.sh . project` afterwards and show the value or its error. Skip this offer when the tools are absent or the file already exists.
5. Run `sh .claude/scripts/kb-dashboard.sh .`.
6. Report to the user:
   - how many files were created (the `+` lines from step 1), or that the structure was already complete
   - the folder HTML pages go to, from `sh .claude/scripts/pages-config.sh . dir`
   - which sections were added, renamed, removed, or kept, and the `/b-knowledge` invocation that fills each file, or that the user declined them
   - the current required-file progress, from `sh .claude/scripts/kb-status.sh . --gate` (ignore its exit code here; you are only reporting)
   - the stack facts `/b-review` may miss. Look in the code for the migration folder, the UI template extensions, how the code calls an HTTP client and the ORM, how a route or handler is declared, and where scripts live. List each one that no built-in trigger in `.claude/skills/requesting-code-review/review-domains/registry.md` matches, and ask whether to record them now. They belong in the Review triggers table of `CONVENTIONS.md`, which `/b-knowledge conventions` fills, so on a yes run that command instead of writing them here
   - guardrail setup. When `operations/commands.md` already records the project commands, propose `/b-guardrails`. Otherwise say to run it after `/b-knowledge` fills the commands and architecture. Do not run it inside onboarding.
7. End with the next step. While any required file is unfilled, that is `/b-knowledge`, which fills all of them in one run. When every required file is filled and the project has neither committed pre-commit configuration nor a filled `Module boundary check:` line in `CONVENTIONS.md`, that is `/b-guardrails`. Otherwise it is `/b-task`.

## Rules

- Do not write any knowledge-base content yourself. This command creates empty structure only. Content comes from `/b-knowledge`, where the user is the author.
- Do not read or summarise the client's existing `docs/`. If the project has its own documentation, mention that `/b-knowledge` will link to it rather than copy it.
- Never write inside `.claude/`, except the project's `pages.yml` in step 3 and `plane.yml` in step 4 after the user approves.
- The project's `pages.yml` in `.claude/` is its own file, which an upgrade keeps. Never overwrite it once it exists.
- The optional pages (database, API conventions, and the rest) are not created here. The dashboard still lists them; `/b-knowledge <section>` creates them when the project needs them, or marks them not applicable, which shows as `[-]`.

## Output shape

    ✓ Created 6 files under knowledge-base/

    Required files: 0/6

    → Next: /b-knowledge
