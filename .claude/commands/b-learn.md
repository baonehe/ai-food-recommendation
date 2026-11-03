---
name: b-learn
description: Write the lesson learned from a shipped task, and index it into the developer's growth ledger
argument-hint: "[task-name]"
---

# /b-learn [task-name]

Learns from the named task, or the newest `shipped` entry.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest `shipped` entry from `sh .claude/scripts/task-list.sh .`. If there is none, say so and point at `/b-ship`.
2. Run `sh .claude/scripts/learn-gate.sh . <task-name>`. If it fails, print its output verbatim and **stop**.
3. Read `requirement.md`, `plan.md` and every `plan.vN.md`, `progress.md`, `review.md`, and `summary.md` in the task folder. Run `sh .claude/scripts/transcript-signals.sh . <task-name>` and read its output. It finds matching local transcripts and prints only tool counts, refused commands, repeated reads and calls, and questions put to the user. Never open or copy a raw transcript. When it prints nothing, record that limit and use the task artifacts.
4. Run `sh .claude/scripts/review-counts.sh . <task-name>` and copy its lines into the findings block unchanged. It prints one row per domain the review ran, with its 🔴 count, and leaves out every finding the user called a false positive. A domain reviewed with no 🔴 is still recorded, at `0`. That is evidence the domain came back clean. If it prints nothing, because `review.md` is absent, or exits 3, because `review.md` is malformed, leave the block empty and say why; the lesson still stands on its other headings.
5. For each domain in that block, run `sh .claude/scripts/growth-report.sh --domain <name>` so the questions below can cite the earlier task by name where the same domain recurred.
6. **Ask at most three questions**, derived from the artifacts and transcript signals. Ask "What took longest to find, and where should the next agent find it?" only when the evidence does not answer it. Propose a `knowledge-base/` pointer to that file, section, or command. When a repeated-read or repeated-call signal shows costly navigation, propose that pointer or a short script that makes the lookup cheaper. When a refused signal or question shows a fact the agent could not reach, propose the access: a command for `operations/commands.md` through `/b-knowledge operations`, or an allow rule the user adds to the project's `.claude/settings.local.json`. Ask for no permission and write neither change. For example:

       review.md has 3 🔴 in `security`, the same domain as
       2026-07-12-add-webhook. What did both changes have in common?

   Ask them one at a time.
7. Write `lesson-learned.md` from `.claude/templates/task-lifecycle/lesson-learned.md`, substituting `{{SLUG}}` and `{{DATE}}`. Name the technique this task used. "Used good practices" is not a technique. Write every heading even when the honest answer is "nothing".
8. Run `sh .claude/scripts/growth-index.sh .` and show the changed rows. If it exits non-zero, report the ledger step as skipped and continue. The lesson file is the artifact, not the ledger.
9. Before proposing anything, include each verified user correction in the task artifacts as a proposed rule or pointer, then search `knowledge-base/` and `growth/targets.md` under the directory `sh .claude/scripts/growth-home.sh` prints for each lesson's domain and key terms. When an entry already says the same thing, propose an edit to that entry, quoting it, in place of a new one. When it already says all of it, drop the lesson and say so. Then propose the `/b-knowledge` commands the remaining lessons imply. If a domain in the findings block crossed the recurrence threshold, also propose the wording for a new entry in `targets.md`, starting `(domain)` so `skill-select.sh` can load it (see `.claude/templates/developer/targets.md`). Write neither; the developer decides.
10. Read the lint and check commands in `knowledge-base/operations/commands.md` and the project's CI configuration before proposing a mechanism. When a matching check already exists but CI or the local workflow does not run it, or the check is broken, report that wiring or breakage as the finding. Otherwise, for a lesson that recurs, first ask whether a mechanism could enforce it: a lint rule, a type, a test, a script, or a hook. If one could, propose that mechanism and name where it would live. When a pattern in a shell command or a file path can catch the mistake, the cheapest hook is a guard rule: on a yes, run `sh .claude/scripts/kb-resolve.sh . guard <name>`, fill its pattern and message, show it matching the mistake, and set `enabled: true`. When the project has neither committed pre-commit configuration nor a filled `Module boundary check:` line in `CONVENTIONS.md`, propose `/b-guardrails` for project-wide enforcement. Propose text (a convention, a target) only for what needs judgment. Text works only when someone remembers to read it; a mechanism fails the build whether they remember or not.
11. End with `→ Next: /b-task`.

## Rules

- Never write to `knowledge-base/` outside this task's folder.
- Never edit `targets.md`. Propose the wording; the developer pastes it in.
- Write `lesson-learned.md` even when every heading's honest answer is "nothing". An absent file cannot say whether three tasks in a row taught nothing, or nobody ran `/b-learn`.
- No grading, no new findings. That was `/b-review`.
- Never write inside `.claude/`.

## Output shape

    Findings by domain: security 3, data 0

    security recurs in 3 of the last 10 tasks, same as 2026-07-12-add-webhook
    and 2026-07-20-refactor-auth.

    Lesson written: knowledge-base/tasks/2026-08-07-add-export/lesson-learned.md

    Ledger updated:
      my-project  2026-08-07-add-export  2026-08-07  security  3
      my-project  2026-08-07-add-export  2026-08-07  data      0

    Consider: /b-knowledge convention (naming the retry pattern used here)
    Consider adding to targets.md, because security recurred in 3 of the last 10 tasks:
      (security) I can name the authorisation check that protects every
      endpoint I touch, before /b-review tells me
    Consider a mechanism before text, because the missing authorisation check recurred:
      a test that calls every route unauthenticated and expects 401

    → Next: /b-task
