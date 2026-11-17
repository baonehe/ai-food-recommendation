---
name: baozi-verify-features
description: Generate a project's verification skill and feature map, or drive every mapped feature to keep them honest. Not for checking one fix
argument-hint: "setup | maintain"
---

# /baozi-verify-features setup | maintain

> [!SUMMARY]
> `setup` writes the project's verification skill to `skills/verify-<app>/SKILL.md` under `.claude/`, and seeds the feature map in `knowledge-base/features/`. The skill is for an agent that reads it cold, mid-task, having never seen the app: it launches the app, checks its health, drives it as a user would, and keeps the evidence.
>
> `maintain` drives every mapped feature once with the skill, and sorts each finding into a stale description, a gap in the skill, or a broken product.

An upgrade keeps the skill, because it is the project's own file. `claude-write-guard.sh`, when a project wires it, lets this command write it, because no release ships a skill named `verify-*`.

Run the section `$ARGUMENTS` names. For any other value, show the usage line and stop.

## Setup

1. Refuse and stop when:
   - `knowledge-base/` does not exist. Say `/baozi-setup-knowledgebase` creates it.
   - A `skills/verify-*/SKILL.md` already exists under `.claude/`. Name it, and say setup writes only the first skill and `/baozi-verify-features maintain` keeps it true.
2. **Interview the repo, not the user.** Answer each question from the code and the project's docs, run the command that answers an observable fact, and keep each answer's source.

   | Question | Where to look |
   | --- | --- |
   | Surface: web UI, CLI or TUI, desktop, API, mobile, or library? Pick one and note the rest | Entry points, routes, `bin/`, the README |
   | Run: how does the app start, on which port, with which env vars, seed data, and auth? | `knowledge-base/operations/commands.md`, package scripts, `Makefile`, the README quickstart |
   | Drive: how can an agent interact with it? | The repo's harness: Playwright or Cypress specs, expect scripts, curl endpoints, a debug port |
   | Drive, when the repo has no harness | Browser or CDP for web and Electron, tmux or a PTY for CLI and TUI, plain HTTP for services |
   | Observe: what evidence can be captured? | Screenshots, terminal transcripts, response bodies, logs, exit codes, database state |
   | Isolate: can two instances run side by side (ports, data directories, profiles)? | Config defaults, hard-coded ports, lock files |

   If the checkout does not build or start as it is, report exactly what fails and stop, since a skill written against a broken base teaches wrong steps. When a missing asset the app never serves blocks startup, the skill may create it as verification scaffolding and remove it in Cleanup.
3. **Ask once**, only what the code cannot show, such as a test account's credentials or whether a shared dev instance may be driven. Use the format of `.claude/rules/autonomy.md`, with your best guess on each `➡️` line so "ok" answers it. Take the app's slug from the package or repo name, and name it in the report.
4. **Write the skill** at `skills/verify-<app>/SKILL.md` under `.claude/`.
   - The frontmatter has `name: verify-<app>` and a `description` that names the app, the surface, and when to reach for the skill. Without both, the skill never registers or never gets chosen.
   - The H1 is `# Verify <app>`. Under it, add the line `Draft: never run`, which step 6 replaces. Then write one paragraph for an agent that reads the skill cold: what the app is, which surface a user touches, and what the skill proves.
   - Then write these six sections in order, with this project's real commands and stable handles: ARIA labels, data attributes, prompt strings, route paths.
     - `## Launch`: the exact start command, the ready signal such as a log line, an answering port, or a prompt, and the ports, env vars, seed data, auth, and teardown. A short-lived CLI or TUI is built once, and each drive starts in its own PTY or tmux session.
     - `## Doctor`: one read-only check that the instance is worth driving, such as process up, right build, port owned by this run, and auth valid. The agent runs it first, and again whenever something looks off.
     - `## Drive`: the recipe from the Drive answers in step 2, with stable handles over coordinates and tab order. Point to `knowledge-base/features/` for each feature's recipe instead of copying it.
     - `## Evidence`: drive the real user path, never a test-only endpoint. Capture the action, the resulting state, and side effects such as files written or rows inserted. Mock only behind an existing production boundary, and for a dry run, observe what it skips. Name a folder the project already ignores, or one outside the repo, that Cleanup keeps.
     - `## Cleanup`: kill what this run started, never a process by name, and remove scratch state, never the evidence. It runs after every failed attempt too.
     - `## Helpers`: each script the skill ships, executable, with a real invocation. Write `None.` when it ships none.
5. **Seed the feature map.** Pick 3 to 5 user-facing features from routes, commands, menus, or docs. Draft each entry from the code and show it as a patch with its path and full content, together with `knowledge-base/features/README.md`: one line per feature, then the baseline preconditions and driving conventions every recipe shares. After the user's yes, write only the approved entries.
   - Create each with `sh .claude/scripts/kb-resolve.sh . feature <name>`, replace its guidance comments with the approved text, and delete its `<!-- kb:unfilled -->` line.
   - Name only user paths, stable handles, required state, commands, and observable proof. No implementation detail.
6. **Prove the skill once.** Follow its own instructions end to end: launch, doctor, drive one mapped feature, capture evidence, clean up. Then confirm the evidence is still where the skill says, since a cleanup that removed the proof fails this step.
   - Fix what fails, and run the skill's Cleanup after every failed attempt so no process or port is stranded.
   - On a pass, replace `Draft: never run` with `Last proved: <date> at <git rev-parse --short HEAD>`.
   - When the run cannot happen here, for example with no display or no credentials, keep the Draft line with the reason in it, and report the skill as a draft.
7. Run `sh .claude/scripts/kb-dashboard.sh .`. Report the skill's path, the features seeded, what the proof run showed, and whether the skill is proven or a draft.

## Maintain

1. Refuse and stop when no `skills/verify-*/SKILL.md` exists under `.claude/` or `knowledge-base/features/` holds no feature file. Say `/baozi-verify-features setup` writes both.
2. **Fix the index first.** Add a line to `knowledge-base/features/README.md` for each feature file it does not list, from the feature's first sentence, and drop the line of a file that is gone. This sync needs no approval.
3. **Read the source.** Dispatch one `Explore` agent per feature file, all in one message. Each changes nothing, reads its feature file and the source it names, and returns:
   - what the feature does, as the source shows it
   - each place the file disagrees with the source, as `path:line`
   - one live recipe from the skill's Drive section for each entry point the file lists
4. **Drive every feature** once, as the first two bullets of step 8 in `.claude/skills/baozi-test/SKILL.md` say.
   - Run the skill's Doctor again after any failed drive, and keep each drive's evidence under the feature's name.
   - Report a feature that cannot be reached with the missing prerequisite and the route tried. It never counts as driven, and one entry point never counts for another.
5. **Sort the findings** by the agents' reading of the source.

   | Kind | It is this when | What happens |
   | --- | --- | --- |
   | Doc drift | The feature file and the source disagree | A knowledge-base patch, shown to the user, written only after a yes |
   | Harness gap | The app does what the file says, but the skill's recipe cannot reach or observe it | Fixed in the skill, then the feature is driven again once |
   | Product gap | The file and the source agree, and the running app does not do it | Reported to the user with its evidence, and left out of this change |

6. Run the skill's Cleanup, and confirm the evidence is still where the skill says.
7. When every feature was driven and no harness gap is open, set the skill's `Last proved:` line to today's date and `git rev-parse --short HEAD`.
8. Report each feature with its entry points driven, its evidence path, and any finding, then the doc-drift patches waiting for a yes.

## Rules

- Never edit product code. A behavior the app lost is a product gap, and covering it in the skill hides it.
- Never leave a placeholder in the generated skill, or call it proven unless it ran end to end.
- Kill only the processes this run started, never one by name.
- Never write or change a feature entry the user has not approved.
- Never write inside `.claude/` except the `skills/verify-<app>/` folder.

## Output shape

    ✓ skills/verify-shop/SKILL.md (web UI, Playwright)
    ✓ knowledge-base/features/: README.md, search.md, checkout.md, login.md
    ✓ Proved: launch, doctor, drove search, evidence kept in .verify/search/
      Last proved: 2026-10-20 at a1b2c3d

For `maintain`:

    ✓ search: 3 of 3 entry points driven, evidence in .verify/search/
    ⏸ checkout: Doc drift, the file says 2 payment methods and src/pay.ts:41 lists 3. Patch below
    ✗ login: Product gap, the Sign in button stays disabled after a valid email. Evidence in .verify/login/
      Last proved: not updated, login is broken

## Related

- [The test command, whose step 8 drives features with this skill](../baozi-test/SKILL.md)
- [The question format for step 3](../../rules/autonomy.md)
- [The live check that finds the generated skill](../../scripts/live-check.sh)
