---
name: b-verify
description: Generate a project's verification skill and feature map, or drive every mapped feature to keep them honest
argument-hint: "setup | maintain"
disable-model-invocation: true
---

# /b-verify setup | maintain

`setup` writes the project's verification skill to `skills/verify-<app>/SKILL.md` under `.claude/`, and seeds the feature map in `knowledge-base/features/`. The skill is written for an agent that reads it cold, in the middle of a task, and has never seen the app. It launches the app, checks its health, drives it as a user would, and keeps the evidence.

`maintain` drives every feature in the map once, with the skill, and sorts what it finds into a stale description, a gap in the skill, or a broken product. It keeps the map true as the app changes.

An upgrade keeps the skill, because it is the project's own file. `claude-write-guard.sh` lets this command write it, because no release ships a skill named `verify-*`.

Read the argument (`$ARGUMENTS`) and run the matching section. For any other value, show the usage line and stop.

## Setup

1. Refuse in these cases, and stop.
   - `knowledge-base/` does not exist. Say `/b-onboard` creates it.
   - A `skills/verify-*/SKILL.md` already exists under `.claude/`. Name it and say setup writes the first skill only. `/b-verify maintain` keeps it and its map true.
2. **Interview the repo, not the user.** Answer each question from the code and the project's own docs, run the commands that answer an observable fact, and keep the source of each answer.

   | Question | Where to look |
   | --- | --- |
   | Surface: what does a user touch (web UI, CLI or TUI, desktop app, API, mobile app, library)? Pick the primary one and note the rest | Entry points, routes, `bin/`, the README |
   | Run: how does the app start, on which port, with which env vars, seed data, and auth? | `knowledge-base/operations/commands.md`, package scripts, `Makefile`, the README quickstart |
   | Drive: how can an agent interact with it? | An existing harness first (Playwright or Cypress specs, expect scripts, curl-able endpoints, a debug port). Then browser/CDP for web and Electron, a tmux or PTY harness for CLI and TUI, plain HTTP for services |
   | Observe: what evidence can be captured? | Screenshots, terminal transcripts, response bodies, logs, exit codes, database state |
   | Isolate: can two instances run side by side (ports, data directories, profiles)? | Config defaults, hard-coded ports, lock files |

   If the checkout does not build or start as it is, report exactly what fails and stop. A skill written against a broken base teaches wrong steps. When a missing asset that the app never serves blocks startup, the skill may create it, marked as verification scaffolding, and remove it in Cleanup.
3. **Ask once**, and only what the code cannot show, such as which credentials a test account uses or whether a shared dev instance may be driven. Write each question in the format of `.claude/rules/autonomy.md`, with your best guess on its `➡️` line so "ok" answers it. The app's slug is a reversible decision: take it from the package or repo name, and name it in the report.
4. **Generate the skill.** Create `skills/verify-<app>/SKILL.md` under `.claude/` from `.claude/templates/verify-skill/SKILL.md`.
   - Substitute `{{APP}}` and `{{DESCRIPTION}}`. The description names the app, the surface, and when to reach for the skill.
   - Replace every guidance comment with this project's real commands and stable handles: ARIA labels, data attributes, prompt strings, route paths. No `{{` and no guidance comment stays.
   - Under Evidence, name a folder that the project already ignores or that sits outside the repo, and keep it out of Cleanup.
   - A helper script the skill ships is executable, and its invocation is shown in the skill.
   - Under the H1, add one line: `Draft: never run` for now. Step 6 replaces it.
5. **Seed the feature map.** Pick 3 to 5 user-facing features from routes, commands, menus, or docs. For each, draft the entry from the code and show it to the user as a patch, with its path and its full content. Also draft `knowledge-base/features/README.md`: one line per feature, then the baseline preconditions and driving conventions every recipe shares. After the user's yes, write only the approved entries.
   - Create each with `sh .claude/scripts/kb-resolve.sh . feature <name>`, then replace its guidance comments with the approved text and delete its `<!-- kb:unfilled -->` line.
   - Keep implementation detail out. Name only user paths, stable handles, required state, commands, and observable proof.
6. **Prove the skill once.** Run its own instructions end to end: launch, doctor, drive one mapped feature, capture evidence, clean up. Then confirm the evidence still exists where the skill says it does. A cleanup that removed the proof fails this step.
   - Fix what fails. Run the skill's Cleanup after every failed attempt, so a broken run strands no process or port.
   - On a pass, replace the `Draft: never run` line with `Last proved: <date> at <git rev-parse --short HEAD>`.
   - When the run cannot happen here, for example with no display or no credentials, leave the Draft line and put the reason in it. A skill that never ran is a draft, and the report says so.
7. Run `sh .claude/scripts/kb-dashboard.sh .`. Report the skill's path, the features seeded, what the proof run showed, and whether the skill is proven or a draft.

## Maintain

1. Refuse in these cases, and stop.
   - No `skills/verify-*/SKILL.md` exists under `.claude/`, or `knowledge-base/features/` holds no feature file. Say `/b-verify setup` writes both.
2. **Fix the index first.** Compare `knowledge-base/features/README.md` with the feature files on disk. Add a line for each file it does not list, taking the feature's first sentence, and drop the line of a file that is gone. This is a mechanical sync and needs no approval.
3. **Read the source.** Dispatch one `Explore` agent per feature file, all in one message. Each agent changes nothing, reads its feature file and the source that file names, and returns three things.
   - What the feature does, as the source shows it.
   - Each place the file disagrees with the source, cited as `path:line`.
   - One live recipe from the skill's Drive section for each entry point the file lists.
4. **Drive every feature.** Run the skill's Doctor before the first drive, and again after any failed drive. Drive each feature once through each entry point its file lists, and keep each drive's evidence in the folder the skill names, under the feature's name. A feature that cannot be reached is reported with the missing prerequisite and the route tried. Never count it as driven, and never count one entry point as another.
5. **Sort the findings.** The agents' reading of the source decides which kind each one is.

   | Kind | It is this when | What happens |
   | --- | --- | --- |
   | Doc drift | The feature file and the source disagree | A knowledge-base patch, shown to the user, written only after a yes |
   | Harness gap | The app does what the file says, but the skill's recipe cannot reach or observe it | Fixed in the skill, then the feature is driven again once |
   | Product gap | The file and the source agree, and the running app does not do it | Reported to the user with its evidence, and left out of this change |

6. Run the skill's Cleanup. Confirm the evidence still exists where the skill says it does.
7. When every feature was driven and no harness gap is still open, set the skill's `Last proved:` line to today's date and the output of `git rev-parse --short HEAD`.
8. Report each feature with its entry points driven, its evidence path, and any finding, then the doc-drift patches still waiting for a yes.

## Rules

- Never edit product code. A behavior the app lost is a product gap to report, and covering it in the skill hides it.
- Never leave a placeholder in the generated skill.
- Never call the skill proven unless it ran end to end.
- Kill only the processes this run started, never one by name.
- Never write a feature entry, or change one, that the user has not approved.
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
