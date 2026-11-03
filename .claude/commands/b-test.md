---
name: b-test
description: Run the project's tests for a built task and record the result
argument-hint: "[task-name]"
---

# /b-test [task-name]

Runs the tests for the named task, or the newest `implementing` or `tested` entry.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest `implementing` or `tested` entry from `sh .claude/scripts/task-list.sh .`, or a `reviewed` entry whose next step is `/b-test`. If there is none, say so and point at `/b-implement`.
2. Run `sh .claude/scripts/debug-tag-check.sh . <task-name>`. If it lists any added line tagged `[DEBUG-<hex>]`, print the lines and stop without running tests or writing a new report. Return to `/b-implement-debug` to remove the temporary logs. If the script cannot find the base, use `Base` in the approved plan as `/b-test` step 7 does, then retry.
3. Read the full-suite command from `plan.md` under **Answered up front** and check it against `operations/commands.md`. If it is missing, still `<!-- kb:unfilled -->`, or `None`, copy `.claude/templates/task-lifecycle/test-report.md` into the task folder, substituting `{{SLUG}}`, `{{DATE}}`, `{{COMMAND}}` with `none`, and `{{TESTS_RUN}}` with `0`. Set the status line to `> [!QUOTE] Not applicable`, and replace the body below the header with `<!-- task:n-a -->` and one line saying why: no test command is recorded. Copy `Waived: <reason>` from the approved plan when present; otherwise end with `→ Next: /b-plan`. `test-gate.sh` refuses to ship without a waiver. With a waiver, report it and end with `→ Next: /b-review`.
4. Run the recorded test command.
5. Write `test-report.md` from the template, substituting `{{SLUG}}`, `{{DATE}}`, `{{COMMAND}}`, and `{{TESTS_RUN}}` with the number of tests the command's own output says it ran: pass/fail counts under **Result**, each failing test's name and error under **Failures**. Set the status line to `> [!SUCCESS] Pass` or `> [!DANGER] Fail` to match. `task-list.sh` reads it to route the next command, and `test-gate.sh` reads it before `/b-ship`. Keep a `Waived:` line, a **Baseline**, a **Base run**, a **Measurement**, or a **Visual diff** from the report this one replaces.
6. If `plan.md`'s header says Kind `refactor`, follow the In `/b-test` step of `.claude/playbooks/refactor.md`. It measures **Baseline** on the base commit when the report has none. `test-gate.sh` refuses a refactor that runs fewer tests than its baseline unless the approved plan names every deleted test and its existing interface replacement under **Replaced tests**, one `- Waived: old -> replacement` line per test. Copy those entries into the report without `Waived:` as execution evidence. If the Kind is `fix`, follow the In `/b-test` steps of `.claude/playbooks/fix.md` instead. They run the task's new and changed tests on the base commit and record the failing count under **Base run**. `test-gate.sh` refuses a fix whose base run failed nothing. If the Kind is `perf`, follow the In `/b-test` steps of `.claude/playbooks/perf.md`. They run the plan's measurement command on the base commit and on the branch, and record both numbers under **Measurement**. If the Kind is `visual-parity`, follow the In `/b-test` steps of `.claude/playbooks/visual-parity.md`. They capture each listed screen on the base commit and on the branch, and record each image diff under **Visual diff**.
7. Run `sh .claude/scripts/skill-select.sh . <task-name>`. If it lists `accessibility`, the change touches UI paths. Invoke the `browser-testing-with-devtools` skill (Skill tool), open each changed page in a real browser, and record under **Browser check** what was checked and what it showed. Start that section with the mode actually reached, `Reached: browser`, `Reached: screenshot`, or `Reached: code only`, and say why when it is not `browser`. A check that only read the code is not a browser pass. A defect it finds is a failure: list it under **Failures** and set the status to Fail. If the skill cannot run, write why under **Browser check** and tell the user. If `skill-select.sh` exits 3, use `Base` in the approved plan with `sh .claude/scripts/base-ref.sh --set . <branch>` and run it again. If that ref no longer exists, end with `→ Next: /b-plan`.
8. Read `## Features to verify` in `plan.md`. When it lists features, drive each one on the running app with the project's verification skill, the skill whose name starts with `verify-` in its skills folder (Skill tool). Do it again on every run, because the code changed.
   - Run the skill's Launch and Doctor first, and its Cleanup last.
   - For each listed feature, follow `knowledge-base/features/<name>.md`: drive every entry point it lists, and keep the evidence in the folder the skill names.
   - Drive at least one success case and at least one failure case for each listed feature. Take a failure case from the requirement's acceptance criteria or from the feature entry's `## Failure cases`, such as a save the server refuses, which must show an error and never Saved.
   - Record a drive that one command performs with `sh .claude/scripts/live-check.sh run . <task-name> <feature> <success|failure> <evidence-dir> --expect 0 -- <command...>`. Write `--expect 0` for a drive that must succeed, `--expect nonzero` for a failure case that must exit non-zero, and `--expect 2`, or another number, when the case must exit with that code. Record any other drive, such as one through a browser, with `sh .claude/scripts/live-check.sh record . <task-name> <feature> <success|failure> <pass|fail> <evidence-file> -- <what was done>`. Keep the evidence in the folder the verification skill names.
   - After the last drive, run `sh .claude/scripts/live-check.sh render . <task-name>`. It writes **Live check** from `live-check.tsv`, so type no bullet there. `test-gate.sh` refuses a listed feature with no passing success row or no passing failure row.
   - A feature that cannot be driven, or a defect the drive finds, is a failure. List it under **Failures** with the missing prerequisite or the route tried, and set the status to Fail.
   - When the plan lists a feature and the project has no verification skill, stop and say the plan is wrong. Point at `/b-verify setup`.
9. Report the counts and end with:
   - any failure → `→ Next: /b-implement-debug`
   - all pass → `→ Next: /b-review`

## Rules

- Do not fix a failing test here. `/b-test` reports; `/b-implement` fixes.
- Resolve a question from **Answered up front** in `plan.md`; decide and log a reversible detail; send a changed spec to `/b-plan` without asking here.
- **A run always writes `test-report.md`, even a `task:n-a` one.** An absent file must always mean nobody ran `/b-test`.
- In a batch worktree, every question this command would put to the user goes to `sh .claude/scripts/batch-store.sh ask . "<the question>"` instead. When it exits 0, the batch report now carries the question. Stop there and leave the step unfinished. When it exits 1, this is not a batch run, so ask the user as the step says.
- Never write inside `.claude/`.

## Output shape

    Command: npm test

    12 passed, 1 failed

    ✗ OrderService > cancel refunds the full amount
      expected 4200 got 4000

    Live check: search driven, evidence .verify/search/results.png

    → Next: /b-implement-debug
