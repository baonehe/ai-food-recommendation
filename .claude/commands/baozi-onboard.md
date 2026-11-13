---
name: baozi-onboard
description: Create or extend this project's knowledge-base skeleton
disable-model-invocation: true
---

# /baozi-onboard

Creates the seven required files of `knowledge-base/`. `/baozi-knowledge` creates every other page when it first needs one. A rerun adds missing files, and after the user's yes it brings an existing file up to its template by adding, renaming, or removing sections.

## Steps

1. Run `sh .claude/scripts/scaffold.sh .` from the project root.
   - Each `~` line names a section a newer template has and the existing file lacks. Each `-` line names a section the template retired, and the heading that replaced it when there is one.
   - If there are any, list them grouped by file and ask once: "Update these files to the current templates? yes, or no". Say that a retired section with no answer is removed, one with answers is renamed to its replacement or kept, and new sections go at the end.
   - On an explicit yes, run `sh .claude/scripts/scaffold.sh . --retire-sections <rel>...` first, then `sh .claude/scripts/scaffold.sh . --add-sections <rel>...`, each with every listed file's path relative to `knowledge-base/`. On anything else, change nothing.
   - Each `!` line from `--retire-sections` is a retired section that still holds answers no current heading takes. It stays in the file until `/baozi-knowledge` moves or deletes it with the user.
2. Check whether the project has a `pages.yml` in its own `.claude/` folder.
   - When it does not, ask once where Baozi should write HTML pages such as review pages, and offer `docs`. Copy `.claude/templates/pages.yml` into the project's `.claude/` folder under the name `pages.yml`, with the answer as `dir`. Then run `sh .claude/scripts/pages-config.sh . dir`. On a non-zero exit, ask again.
   - When it does, skip the question.
3. When the Plane MCP tools are present, offer to create the project's `.claude/plane.yml` from `.claude/templates/plane.yml`. Ask for the project identifier and the user's explicit yes before writing this project-owned config. Run `sh .claude/scripts/plane-config.sh . project` afterwards and show the value or its error. Skip this offer when the file already exists. When the tools are absent, run `sh .claude/scripts/plane-mcp-check.sh .` and show its output instead.
4. Widen the Bash allowlist with the project's own test, build, and read-only check commands. Run `sh .claude/scripts/allowlist.sh .`, which finds them from the stack and from the full-suite command in `knowledge-base/operations/commands.md`.
   - When it prints nothing, say that no known stack was found and skip the rest of this step.
   - Otherwise show its rules and ask once: "Add these rules to `.claude/settings.local.json`? yes, or no". Say that each rule is one bare command, so the same command with extra arguments still asks, and that the script adds no push, publish, deploy, delete, or package install or download command and never touches an `ask` or `deny` rule.
   - On an explicit yes, run `sh .claude/scripts/allowlist.sh . --apply` and show its `+` lines. On anything else, change nothing. A rule the file already holds in any list is not added again, so a rerun after `/baozi-knowledge` records the full-suite command adds only that command.
5. Run `sh .claude/scripts/switches-init.sh .` and show its output. It copies `.claude/templates/switches.yml` into the project's `.claude/` folder as `switches.yml` when none exists, and carries over any value from the project's older flow and quick files. It never changes an existing file. Ask nothing, because the file holds only defaults and values the project already set.
6. Run `sh .claude/scripts/kb-dashboard.sh .`.
7. Report to the user:
   - how many files were created (the `+` lines from step 1), or that the structure was already complete
   - the folder HTML pages go to, from `sh .claude/scripts/pages-config.sh . dir`
   - the allowlist rules added to `.claude/settings.local.json`, or that the user declined them or no stack was found
   - whether `switches.yml` was created or already existed, and that `sh .claude/scripts/switches.sh .` lists every switch
   - which sections were added, renamed, removed, or kept, and the `/baozi-knowledge` invocation that fills each file, or that the user declined them
   - the current required-file progress, the `Progress: x/y required files.` line from `sh .claude/scripts/kb-status.sh . --gate`, with its warnings. Ignore its exit code here; you are only reporting
   - the stack facts `/baozi-review` may miss. Look in the code for the migration folder, the UI template extensions, how the code calls an HTTP client and the ORM, how a route or handler is declared, and where scripts live. List each one that no built-in `triggers:` or `content:` line matches, in the frontmatter of each domain file `.claude/references/review-domains/registry.md` lists, and ask whether to record them now. They belong in the Review triggers table of `CONVENTIONS.md`, which `/baozi-knowledge conventions` fills, so on a yes run that command instead of writing them here
   - guardrail setup. When `operations/commands.md` already records the project commands, propose `/baozi-guardrails`. Otherwise say to run it after `/baozi-knowledge` fills the commands and architecture. Do not run it inside onboarding.
8. End with the next step. While any required file is unfilled, that is `/baozi-knowledge`, which fills all of them in one run. When every required file is filled and the project has neither committed pre-commit configuration nor a filled `Module boundary check:` line in `CONVENTIONS.md`, that is `/baozi-guardrails`. Otherwise it is `/baozi-task`.

## Rules

- Do not write any knowledge-base content yourself. This command creates empty structure only. Content comes from `/baozi-knowledge`, where the user is the author.
- Do not read or summarise the client's existing `docs/`. If the project has its own documentation, mention that `/baozi-knowledge` will link to it rather than copy it.
- Never write inside `.claude/`, except the project's own `pages.yml` in step 2, `plane.yml` in step 3, `settings.local.json` in step 4, and `switches.yml` in step 5. The user approves the first three. An upgrade keeps all four, so never overwrite one that exists. Step 4 only adds allow rules to the file.
- The dashboard lists the optional pages too. `/baozi-knowledge <section>` creates one when the project needs it, or marks it not applicable, shown as `[-]`.

## Output shape

    ✓ Created 7 files under knowledge-base/

    Required files: 0/7

    → Next: /baozi-knowledge
