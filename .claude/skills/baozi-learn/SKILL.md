---
name: baozi-learn
description: Write the lesson learned from a task with a recorded outcome and index it into the developer's growth ledger, or, with growth, show the active learning targets and what keeps recurring in that ledger
argument-hint: "[task-name | growth]"
---

# /baozi-learn [task-name | growth]

Learns from a named task with a recorded outcome, shipped or not, or the newest `shipped` entry. With `growth`, it runs the growth report instead.

## Growth report

When `$ARGUMENTS` is `growth`, run `sh .claude/scripts/growth-report.sh`, print its output verbatim, and stop. This produces no artifact and changes no state. Report what recurs; never diagnose or recommend material, because the developer draws the conclusion.

    Targets: none
    Recurring: security 3/10 (target, 2 projects, last 2026-08-07), data 2/10 (approaching, 1 project, last 2026-07-20)
    Fading: performance, no 🔴 in the last 5 tasks
    Last 10 tasks:
      2026-08-07  my-project/2026-08-07-add-export
      2026-07-20  my-project/2026-07-20-refactor-auth
      ...

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --newest shipped` prints. If it exits 1, say so and point at `/baozi-handover`.
2. Run `sh .claude/scripts/learn-gate.sh . <task-name>`. If it fails, print its output verbatim and **stop**.
   - Run `sh .claude/scripts/summary-status.sh . <task-name>`, which marks the summary Merged once its PR or MR is merged. On a non-zero exit, print the error and continue with the lesson.
3. Read the task artifacts that exist: `requirement.md`, `plan.md` and every `plan.vN.md`, `progress.md`, `review.md`, `summary.md`, and `resume.md`. When there is no summary, identify the stopping outcome the gate accepted, in order of the reason of a skipped `learn` or `ship` step in `steps.yml`, `On hold:`, **Blocked on**, then the resume note. Run `sh .claude/scripts/transcript-signals.sh . <task-name>`, which finds the matching local transcripts and prints only tool counts, refused commands, repeated reads and calls, and questions put to the user. Never open or copy a raw transcript. When it prints nothing, record that limit and work from the artifacts.
4. Run `sh .claude/scripts/review-counts.sh . <task-name>` and copy its Markdown table unchanged into the findings block, with no hard tabs. It prints one row per reviewed domain with its 🔴 count, leaving out findings the user called false positives, and a domain with no 🔴 is recorded at `0` as evidence it came back clean. When it prints nothing because `review.md` is absent, or exits 3 because it is malformed, leave the block empty and say why.
5. For each domain in the block, run `sh .claude/scripts/growth-report.sh --domain <name>`, so a question can cite an earlier task where the domain recurred.
6. **Ask at most three questions**, one at a time, drawn from the artifacts and signals. For example:

       review.md has 3 🔴 in `security`, the same domain as
       2026-07-12-add-webhook. What did both changes have in common?

   - Ask "What took longest to find, and where should the next agent find it?" only when the evidence does not answer it, and propose a `knowledge-base/` pointer to that file, section, or command.
   - A repeated-read or repeated-call signal shows costly navigation: propose that pointer, or a short script that makes the lookup cheaper.
   - A refused command or a question shows a fact the agent could not reach: propose the access, a command for `operations/commands.md` through `/baozi-knowledge operations`, or an allow rule the user adds to `.claude/settings.local.json`. Write neither change.
7. Run `sh .claude/scripts/task-doc.sh . <task-name> lesson-learned`. Name the technique the task used; "used good practices" is not one. Write every heading, even when the honest answer is "nothing".
   - Without `summary.md`, add **Task outcome** before the template's first section. Quote the stopping outcome from step 3 and cite its file and field or section. State that no shipping summary exists and name the checks the task did not run. An unrecorded check is unknown. Create no `summary.md`, and leave the requirement, progress, and resume note intact.
8. Run `sh .claude/scripts/growth-index.sh .` and show the changed rows. On a non-zero exit, report the ledger step as skipped and go on, since the lesson file is the artifact.
9. Turn each verified user correction in the task artifacts into a proposed rule or pointer. Search `knowledge-base/` and the `growth/targets.md` under the directory `sh .claude/scripts/growth-home.sh` prints for each lesson's domain and key terms. When an entry already says part of it, propose an edit to that entry, quoting it; when it says all of it, drop the lesson and say so. Propose the `/baozi-knowledge` commands the remaining lessons imply. When a domain crossed the recurrence threshold, also propose a `targets.md` entry starting `(domain)`, so the Standards axis of `/baozi-review` reads it on every review, as `.claude/templates/developer/targets.md` shows. Write neither; the developer decides.
10. **Mechanism before text.** Read the lint and check commands in `knowledge-base/operations/commands.md` and the CI configuration first.
    - A matching check that exists but CI or the local workflow does not run, or that is broken: report the wiring or breakage as the finding.
    - A recurring lesson a lint rule, a type, a test, a script, or a hook could enforce: propose that mechanism and where it would live. When a pattern in a shell command or a file path catches the mistake, the cheapest is a guard rule: on a yes, run `sh .claude/scripts/kb-resolve.sh . guard <name>`, fill its pattern and message, show it matching the mistake, and set `enabled: true`.
    - No committed pre-commit configuration and no filled `Module boundary check:` line in `CONVENTIONS.md`: propose `/baozi-guardrails` for project-wide enforcement.
    - Propose text, a convention or a target, only for what needs judgment. Text works only when someone remembers to read it; a mechanism fails the build either way.
11. End with `→ Next: /baozi-task`.

## Rules

- Never write to `knowledge-base/` outside this task's folder, except the `knowledge-base/guards/<name>.md` file step 10 creates on a yes, and never edit `targets.md`. Propose the wording; the developer pastes it in.
- Write `lesson-learned.md` even when every answer is "nothing". An absent file cannot tell three tasks that taught nothing from nobody running `/baozi-learn`.
- No grading and no new findings. That was `/baozi-review`.
- Base each lesson on recorded work and its outcome. A stopping reason proves why work stopped; it does not prove that an untested change works.

## Output shape

    Findings by domain: security-review 3, code-review 0

    security-review recurs in 3 of the last 10 tasks, same as 2026-07-12-add-webhook
    and 2026-07-20-refactor-auth.

    Lesson written: knowledge-base/tasks/2026-08-07-add-export/lesson-learned.md

    Ledger updated:
      my-project  2026-08-07-add-export  2026-08-07  security-review  3
      my-project  2026-08-07-add-export  2026-08-07  code-review      0

    Consider: /baozi-knowledge convention (naming the retry pattern used here)
    Consider adding to targets.md, because security-review recurred in 3 of the last 10 tasks:
      (security-review) I can name the authorisation check that protects every
      endpoint I touch, before /baozi-review tells me
    Consider a mechanism before text, because the missing authorisation check recurred:
      a test that calls every route unauthenticated and expects 401

    → Next: /baozi-task
