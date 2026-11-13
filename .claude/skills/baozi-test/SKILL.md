---
name: baozi-test
description: Run the project's tests for a built task and record the result
argument-hint: "[task-name]"
---

# /baozi-test [task-name]

Runs the tests for the named task, or the newest `implementing` or `tested` entry.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --newest implementing,tested` prints, or when it exits 1, the name `sh .claude/scripts/task-list.sh . --next /baozi-test` prints. If both exit 1, say so and point at `/baozi-implement`.
2. Run `sh .claude/scripts/debug-tag-check.sh . <task-name>`. If it lists an added line tagged `[DEBUG-<hex>]`, print the lines and stop without testing or writing a report, and go back to `/baozi-implement-debug` to remove the logs. If it exits 3, follow what it prints, as step 7 does.
3. Read the full-suite command under **Answered up front** in `plan.md` and check it against `operations/commands.md`. When it is missing, still `<!-- kb:unfilled -->`, or `None`:
   - Run `sh .claude/scripts/task-doc.sh --force --status "[!QUOTE] Not applicable" --n-a "No test command is recorded." . <task-name> test-report COMMAND=none TESTS_RUN=0`.
   - Copy `Waived: <reason>` from the approved plan when it has one, report it, and end with `→ Next: /baozi-review`. Without one, end with `→ Next: /baozi-plan`, since `test-gate.sh` refuses to ship without a waiver or the user's skip mark for the test step in `steps.yml`.
4. Run the recorded test command.
5. Write the report.
   - Save any `Waived:` line from the old `test-report.md`, and its **Baseline**, **Base run**, **Measurement**, and **Visual diff** sections.
   - Run `sh .claude/scripts/task-doc.sh --force . <task-name> test-report COMMAND=<command> TESTS_RUN=<n>`, where `<n>` is the number of tests the command's own output says it ran.
   - Put pass and fail counts under **Result**, and each failing test's name and error under **Failures**.
   - Run `sh .claude/scripts/task-step.sh --set . <task-name> test Pass` or `Fail`. It writes the status to `steps.yml` and to the report's status line. `task-list.sh` routes the next command from it, and `test-gate.sh` reads it before shipping.
   - Write the saved line and sections back into the new report.
6. Run `sh .claude/scripts/playbook-section.sh <kind> baozi-test` for the Kind in `plan.md`'s header, and follow what it prints from `.claude/playbooks/<kind>.md`. It prints nothing for a kind with no extra run.
   - `refactor` measures a Baseline, `fix` runs its new tests on the base commit, `perf` measures both sides, and `visual-parity` compares screens.
   - When the section runs something on the base commit, do it in a base checkout. Take the base commit from `sh .claude/scripts/base-ref.sh . <task-name>`. If it exits 3, follow what it prints, as step 7 does.
   - Run `sh .claude/scripts/base-worktree.sh add . <task-name> <base-commit>`, which prints the checkout's directory. If an earlier run left a copy, `add` exits 1, so run `sh .claude/scripts/base-worktree.sh remove . <task-name>` first.
   - Run there what the section names, then run `sh .claude/scripts/base-worktree.sh remove . <task-name>`.
7. Run `sh .claude/scripts/skill-select.sh . <task-name>`. When it lists `accessibility`, the change touches UI paths:
   - Run `sh .claude/scripts/browser-mcp-check.sh`, open each changed page in a real browser with the `mcp__chrome-devtools__*` tools, and record under **Browser check** what was checked and what it showed.
   - Start that section with the mode reached, `Reached: browser`, `Reached: screenshot`, or `Reached: code only`, and say why when it is not `browser`. Reading the code is not a browser pass.
   - A defect it finds is a failure: list it under **Failures** and set the status to Fail. If the browser tools are absent, write why under **Browser check** and tell the user.

   If `skill-select.sh` exits 3, follow what it prints, and end with `→ Next: /baozi-plan` when it sends you there.
8. When `## Features to verify` in `plan.md` lists features, drive each one on the running app with the project's verification skill, the `verify-` skill in its skills folder (Skill tool), on every run, because the code changed.
   - Run the skill's Launch and Doctor first, and its Cleanup last.
   - Follow `knowledge-base/features/<name>.md` through every entry point it lists, and keep the evidence in the folder the skill names.
   - Drive at least one success case and one failure case per feature. Take the failure case from the requirement's acceptance criteria or the entry's `## Failure cases`, such as a save the server refuses, which must show an error and never Saved.
   - Record a drive one command performs with `sh .claude/scripts/live-check.sh run . <task-name> <feature> <success|failure> <evidence-dir> --expect 0 -- <command...>`. Use `--expect 0` for a case that must succeed, `--expect nonzero` for one that must fail, or the exact exit code it must return. Record any other drive, such as a browser one, with `sh .claude/scripts/live-check.sh record . <task-name> <feature> <success|failure> <pass|fail> <evidence-file> -- <what was done>`.
   - After the last drive, run `sh .claude/scripts/live-check.sh render . <task-name>`, which writes **Live check** from `live-check.tsv`. Type no bullet there. `test-gate.sh` refuses a listed feature without a passing success row and a passing failure row.
   - A feature that cannot be driven, or a defect a drive finds, is a failure. List it under **Failures** with the missing prerequisite or the route tried, and set the status to Fail.
   - When the plan lists a feature and the project has no verification skill, stop, say the plan is wrong, and point at `/baozi-verify setup`.
9. Fill **Cases** with one line per acceptance criterion in `requirement.md`, in its order, naming the test or the Live check drive that checks it and whether it passed in this run. Tick only a passed line, and write `no test` for a criterion nothing checks. Then report the counts and the criteria with no test, and end with:
   - any failure → `→ Next: /baozi-implement-debug`
   - all pass → `→ Next: /baozi-review`

## Rules

- Do not fix a failing test here. `/baozi-test` reports; `/baozi-implement-debug` fixes.
- Resolve a question from **Answered up front** in `plan.md`, decide and log a reversible detail, and send a changed spec to `/baozi-plan` without asking here.
- **A run always writes `test-report.md`, even a `task:n-a` one.** An absent file means nobody ran `/baozi-test`.

## Output shape

    Command: npm test

    12 passed, 1 failed

    ✗ OrderService > cancel refunds the full amount
      expected 4200 got 4000

    Live check: search driven, evidence .verify/search/results.png

    → Next: /baozi-implement-debug

## Related

- [The report template this command fills](../../templates/task-lifecycle/test-report.md)
- [The gate that reads the report before shipping](../../scripts/test-gate.sh)
- [The command that writes the verification skill step 8 uses](../baozi-verify/SKILL.md)
