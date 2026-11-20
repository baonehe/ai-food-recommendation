---
name: baozi-review
description: Review a task under knowledge-base/tasks/ against its requirement and project standards, running only the review sources the change's risk needs, with a rollout check when the change affects deployment
argument-hint: "[task-name]"
---

# /baozi-review [task-name]

Reviews the named task, or the newest task whose next step is `/baozi-review`. A context that did not write the code checks the full task diff on the first round and reviews changes since the last round when a review base is available. An isolated change with a plain revert gets a light review, `/code-review` and the checks its risk needs. A change with wide or unknown impact gets all four sources through `baozi-reviewer`. It writes findings and any rollout follow-ups to `review.md`. The result names the next command.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-review` prints. If it exits 1, say so and point at `/baozi-implement`.
2. Run `sh .claude/scripts/diff-scope.sh . <task-name>`.
   - **Exit 3, no base.** Follow what it prints, and end with `→ Next: /baozi-plan` when it sends you there. A missing base is not an empty diff, so never write a `task:n-a` review here.
   - **Exit 0, nothing printed.** Run `sh .claude/scripts/task-doc.sh --force --status "[!QUOTE] Not applicable" --n-a "Nothing changed since the task was last touched." . <task-name> review SKILLS=none REVIEWER=none`. Report that and end with `→ Next: /baozi-handover`. A run always writes `review.md`, so an absent file means nobody ran `/baozi-review`.
   - **Otherwise** run `sh .claude/scripts/scope-check.sh . <task-name>`, and handle each path it reports as the `/baozi-review` bullet of `.claude/references/scope-check.md` says.
3. **Choose the review mode.** Run `sh .claude/scripts/review-sources.sh . <task-name>`. Its first line is `light` or `wide`, a tab, and the reason. Its second line is the sources step 6 runs. Recheck it each round. In `light` mode, when this session has not written code for the task, run steps 4 to 8 yourself and write `session` as the Reviewer. This session wrote code for the task when it ran `/baozi-implement` or `/baozi-fix-review` for it, or edited a file in its diff. Otherwise, in `wide` mode or when this session wrote the code, dispatch the `baozi-reviewer` agent (Agent tool) to run steps 4 to 8 under the Rules below, so the review runs in a context that did not write the code. First print this session's Orca handle with `printf '%s\n' "${ORCA_TERMINAL_HANDLE:-none}"` and run `sh .claude/scripts/flow-config.sh . dispatch <task-name>`. When the handle is `none` and that script exits 0, no reviewer tab can exist, so use the Agent tool without reading `.claude/references/role-tab.md` or `.claude/agents/orca-tabs.yml`. Otherwise follow `.claude/references/role-tab.md` first, so a reviewer tab gets the request in place of the Agent tool. Give it the task name, this file's path, the task's `requirement.md`, and both lines `review-sources.sh` printed. Ask for the counts, the 🔴 findings, the code-review level and its reason, and the **Standards not recorded**, **Not checked**, and **Rollout review** lines. Relay what it returns without regrading it. When this session is `baozi-reviewer`, run the steps yourself. If the Agent tool is unavailable, say so, run them yourself, and write `self` as the Reviewer.
4. Run `sh .claude/scripts/review-delta.sh . <task-name>`. Its first field is the mode and its second the base. The range is `<base>..HEAD`. In `full` mode the sources also read plain `git diff` for uncommitted work. In `delta` mode, Round 2 or later, the range holds only what changed since the last round, and `sh .claude/scripts/review-delta.sh . <task-name> --diff` prints it.
   - **Choose the code-review level.** Use `medium` only when `plan.md` records `Risk` as `low` and the task's changed paths and round diff confirm an isolated change with a local revert. Use `high` for everything else, including unknown scope, shared behavior, a public contract, a migration, a config default, or a change that a revert cannot undo. When considering `medium`, run `sh .claude/scripts/risk-areas.sh . <task-name>`. Use `high` if the check fails or reports `security`, `api`, or `data`. Recheck the level each round and give the reason when reporting it.
5. Read the standards. `knowledge-base/CONVENTIONS.md` and `knowledge-base/ARCHITECTURE.md` hold this project's rules. List a page that is missing or still holds `kb:unfilled` under **Standards not recorded** with the `/baozi-knowledge` command that would record it, such as `- CONVENTIONS.md → /baozi-knowledge conventions`. Run `sh .claude/scripts/comment-check.sh . <task-name>` for every comment the change added. Read the Active entries of `growth/targets.md` under the directory `sh .claude/scripts/growth-home.sh` prints, when that file exists. When the step 3 sources line has no `standards`, only list the unrecorded pages and skip the rest of this step.
6. **Run the review sources at once.** Run each source the step 3 sources line names, and no other. Start one `general-purpose` subagent per source with the Agent tool, all in one message, each in the foreground with a fresh context, never a fork, because a fork inherits this context. Pass `run_in_background: false` on every Agent call of this step, because a call that leaves it out can start as a background task. Calls in one message run at the same time, and the reply holds every result. A reviewer that the Agent tool started returns to its caller when its turn ends, so a source still running then reports to that caller, which grades nothing, and nobody writes `review.md`. Give each only what its row names, and ask it to change no file and to return its findings as text. Wait for every one before step 7.

   | Domain | The subagent | Given |
   | --- | --- | --- |
   | `code-review` | Uses the Skill tool to run the `code-review` skill with the argument `<level> <range>`, and returns its findings unchanged | The level and range from step 4 |
   | `security-review` | Uses the Skill tool to run the `security-review` skill, and returns its report unchanged | Nothing else |
   | `spec` | Follows the Spec axis below | The range, `requirement.md`, and `plan.md` |
   | `standards` | Follows the Standards axis below | The range, the standards pages that exist, the `comment-check.sh` output, and the active learning targets |

   - In `light` mode, run `code-review` with the Skill tool yourself, with the argument `<level> <range>`, in the same message as the other subagents, and take its findings unchanged. A subagent around it costs more than the review it runs.
   - `security-review` runs only in `full` mode, because it cannot take a base and reviews the whole branch against `origin`'s default branch. When `git remote get-url origin` exits non-zero, skip it and write `- security-review did not run: no origin remote` under **Standards not recorded**.
   - A subagent that errors, or a Claude Code with no such skill, writes `- <domain> did not run: <reason>` under **Standards not recorded**, and the review goes on with the other sources.
7. **Grade and merge.** Read the lint and format commands in `operations/commands.md`. Skip a finding whose invariant a named check already enforces, and cite that check. Drop a finding on a path outside the step 4 range unless the second bullet below keeps it, and drop one that goes against a scope `requirement.md` or **Answered up front** in `plan.md` chose. Grade every other finding 🔴, 🟡, or 🟢 under the Rules. A `code-review` finding's `failure_scenario` is its `so` clause. Two findings report the same problem when they name the same file, overlapping line ranges, and the same claim of what goes wrong. Merge them into one, keep the strictest grade and its domain, and end its text with `· also raised by <domain>, <domain>` for the other domains. Findings at the same line with different claims stay separate.
   - Before grading, grep every caller of each function, field, or exported name whose signature, return value, or meaning changed in the range.
   - A finding stays when a changed line inside the range causes a failure outside it. Write it at the changed `file:line` inside the range, and name the untouched caller's `file:line` and the wrong outcome in its `so` clause. Every other finding outside the range is still dropped.
   - In `delta` mode the sources see only the step 4 range. `comment-check.sh` and `scope-check.sh` still cover the whole change.
8. In `delta` mode, keep the old findings as the bullet below describes before running `task-doc.sh`. Run `sh .claude/scripts/task-doc.sh --force . <task-name> review "SKILLS=<sources that ran joined by ' · '>" REVIEWER=<baozi-reviewer, session, or self>`. List each part you could not read or run under **Not checked**, and leave that section empty when you read and ran everything. Each finding is a task-list item prefixed with its domain: `- [ ] (domain) file:line: finding`, ticked as `- [x]` once resolved. `/baozi-learn` reads the domain to attribute findings. The **review.md format** section below shows the whole file the gate accepts. Then run `sh .claude/scripts/review-gate.sh . <task-name>`. Exit 3 means `review.md` is malformed: a finding in another form, a domain the Skills header does not list, a Skills domain other than the four above, no Reviewer, or an unrecorded standards page missing under **Standards not recorded**. Fix it until the gate stops exiting 3.
   - Read any prior **Rollout review** before `task-doc.sh` rewrites the report. Fill the section again from current evidence when the task meets the conditions below. Recheck any existing follow-ups. Keep the section empty for other tasks.
   - In `delta` mode, before running `task-doc.sh`, run `sh .claude/scripts/review-delta.sh . <task-name> --carry` and keep its output. Put those lines under their grade headings in the new report after running `task-doc.sh`. For each open finding in a file `sh .claude/scripts/review-delta.sh . <task-name> --paths` lists, read the code again: run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> move <new-line>` for a finding whose code moved, and run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> fixed` for a fixed finding. Add `--text "<fragment>"` before `fixed` when two findings share the line. New findings come only from the step 4 range and carry no marker, so the Round of the file that holds them is the round that raised them.
   - Once the gate stops exiting 3, run `sh .claude/scripts/task-doc.sh --force . <task-name> review-brief ROUND=<round>` and fill each section from the code this round read, as the template's comments say. Read the whole change for it, not only the step 4 range, so the brief describes what will merge. Draw each diagram as a ` ```mermaid ` fence.
9. **Verify each open 🔴 that one source raised alone**, in this session, once the reviewer returns. A 🔴 whose text carries `· also raised by` is kept without a verifier, because step 7 found the same problem in two or more sources. Dispatch one fresh agent per other open 🔴, all at once, with the finding, the path of `review.md`, and the step 4 base commit. It decides only whether the finding is real, and may refute it only by showing, at a `file:line`, the code that makes the named failure impossible. When it is unsure, cannot check, errors, or returns nothing, the finding stands. For each refuted finding, run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> fp "<the verifier's reason>"`. Add `--text "<fragment>"` before `fp` when two findings share the line. The script runs `review-gate.sh` after each tick. Without the Agent tool, skip this step and say the 🔴 findings are unverified.
10. Run `sh .claude/scripts/review-html.sh . <task-name>` and keep the path it prints. A non-zero exit goes into the report and does not stop the command, since `review.md` holds the review and the page is only a view of it.
11. Report the review mode from step 3 and its reason, the round mode, the code-review level and its reason, the findings carried over and new, the page path, the counts with how many 🔴 the verifiers refuted and how many 🔴 were kept without a verifier because two or more sources raised them, the Standards axis `Comments:` line, and the **Not checked** and **Rollout review** lines. End with:
    - open 🔴, Round 1 or 2 → list them and end with `→ Next: /baozi-fix-review`
    - open 🔴, Round 3 or more → list them, say three rounds have not cleared them, and end with `→ Next: ask the user`, who decides whether to fix again, accept a false positive, or go back to `/baozi-plan`. A 🔴 is never passed to `/baozi-handover`
    - none → run `sh .claude/scripts/test-gate.sh . <task-name>`. Its exit 0 ends with `→ Next: /baozi-handover`, exit 1 or 3 ends with `→ Next: /baozi-test` and a line saying the test report does not match the code as it stands, because `/baozi-handover` refuses that report

## Spec axis

The subagent reads `requirement.md` in full and numbers its lines with `nl -ba`, so each finding quotes the line that sets the expected behaviour and cites its number. It reads the scope and **Answered up front** in `plan.md`, then the diff. It reports:

- an agreed behaviour that is missing or only partly built, with the changed `file:line` where it belongs and the input or state that fails
- behaviour in the diff that nobody asked for, quoting the nearest acceptance criterion or Out of scope line
- a requirement that looks built but whose code gives the wrong result, with the case that goes wrong
- a rollout behavior in the approved plan that the diff breaks, such as a promised feature flag that leaves a production path active when the flag is off

It never treats a vague sentence as a license to invent an acceptance criterion, and names the gap for `/baozi-task` or `/baozi-plan` instead. Under 400 words.

## Standards axis

The subagent reports every place the diff breaks a rule in `CONVENTIONS.md` or `ARCHITECTURE.md`, citing the page and the rule. When a page is not recorded, it compares the diff with the files around it and reports only inconsistency within the diff. It skips what a lint or format command already enforces. It also reports:

- each comment `comment-check.sh` printed that says what the code does, its steps, its history, or the feature, task, or ticket it came from, instead of the reason for a decision. A public API docstring, a script's usage header, and a license header are contracts and stay. It ends with one line that counts each kind, such as `Comments: 12 read, 7 decision, 4 code, 1 contract`
- each active learning target the diff touches, as a finding in the target's own words
- each smell from the baseline below that it finds, named and quoted from the hunk

The smell baseline applies even when the project records nothing. A rule in `CONVENTIONS.md` that permits a smell wins, and the smell is not raised. A smell is 🟡 at most.

- **Mysterious Name**: a name that does not say what the code does or holds. Rename it.
- **Duplicated Code**: the same logic in more than one hunk or file. Extract it and call it from both.
- **Feature Envy**: a function that reaches into another object's data more than its own. Move it next to that data.
- **Data Clumps**: the same few fields or parameters that always travel together. Bundle them into one type.
- **Primitive Obsession**: a string or number standing in for a domain concept. Give the concept its own type.
- **Repeated Switches**: the same switch on the same type in several places. Use one map or polymorphism.
- **Shotgun Surgery**: one change that forces edits across many files. Gather what changes together.
- **Divergent Change**: one file edited for several unrelated reasons. Split it so each part changes for one reason.
- **Speculative Generality**: an abstraction, parameter, or hook the requirement does not need. Inline it.
- **Message Chains**: a long `a.b().c().d()` walk the caller should not depend on. Hide it behind one method.
- **Middle Man**: a function or class that only passes calls on. Call the real target.
- **Refused Bequest**: a subtype that ignores or overrides most of what it inherits. Use composition.

Under 400 words.

## Rollout review

Check rollout when the plan calls for a staged release or the task changes a production feature flag, migration, deployment step, or shared production behavior. Read the relevant parts of `plan.md`, the diff, `test-report.md` if it exists, and any recorded project release procedure. Use test evidence that applies to the code under review. Check the controls the project and plan use:

- For a flag, check its default, what happens when it is off and on, and what switching it off can undo. For a migration, check which versions can run against the schema at each step and what happens to written data on rollback.
- For a staged release, check who gets the change first, which signals determine whether to expand or stop, and who can stop or reverse it if the plan assigns an owner.
- For a direct release with broad impact or a rollback that affects data, check how the release plan limits the impact or restores service if the change fails.

Use `- Evidence: <what was checked and where>` for checks backed by a file, test, or recorded procedure. Use `- Before rollout: <action and reason>` for missing or unverified controls that the release needs. Mark checks that need a deployed environment as follow-ups. `/baozi-handover` carries these follow-ups into the PR. A concrete defect raised by a review source still uses the normal finding rules. Rollout actions belong to the project's release process.

## review.md format

Step 8's `task-doc.sh` writes the H1, the status and header lines, and the section headings. Add finding lines and section lines under the headings and change nothing else. The HTML comments it writes may stay or go. A finished `review.md` reads:

```markdown
# Review of cancel-order

> [!WARNING] Findings open
> Created `2026-07-31` · Updated `2026-07-31` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `3f2a9c1` · Tree `8d04e7b`

## 🔴 Blocking

- [ ] (security-review) src/api/order/cancel.ts:42: no authorization check on a state change, so any signed-in user can cancel another user's order · also raised by code-review, spec
- [ ] (code-review) migrations/20260731.sql:8-9: drops orders.legacy_ref with no rollback, so a failed deploy cannot restore the column's data

## 🟡 Should fix

- [ ] (standards) src/api/order/cancel.ts:17: Mysterious Name, `tmp` holds the refund total

## 🟢 Suggestion

- [ ] (spec) tests/order/cancel.test.ts:30: name the test after the acceptance criterion it checks

## Standards not recorded

- CONVENTIONS.md → /baozi-knowledge conventions
- ARCHITECTURE.md → /baozi-knowledge architecture

## Not checked

- the callers of OrderDto in src/generated/orders.ts, which is generated code

## Rollout review

- Before rollout: confirm the backup can restore `orders.legacy_ref` before running the migration.

## Related

None
```

- Every non-blank line under a grade heading is a finding line, `- [ ] (<domain>) <path>:<line>: <finding>`, with `<line>` a number or a range such as `8-9`. Prose, a table, or a quote there fails the gate. A grade with no finding keeps its empty heading.
- The domain is one of the four in step 6, and the Skills header lists it.
- A finding ends in markers, each after ` · `. This command writes `also raised by <domains>` in step 7 and keeps a carried `raised in round <k>`. Only `review-tick.sh` ticks a box, adding `fixed in round <n>`, `false positive: <reason>`, or `accepted: <reason>`.
- Under **Standards not recorded**, a line names an unrecorded page and its `/baozi-knowledge` command, or reads `- <domain> did not run: <reason>`.
- The status line changes only through `sh .claude/scripts/task-step.sh --set . <task-name> review "Findings open"` while a 🔴 is open, or `Cleared` when none is.

## Rules

- **Report only what a source reports.** No findings from general taste, and no raised grade to have something to report. Zero findings is a valid review.
- **A finding needs a `file:line` and a `(domain)` prefix,** and the domain is one of `code-review`, `security-review`, `spec`, and `standards`.
- **A 🔴 names how it fails.** After the finding, a clause starting `so` names the input or state and the wrong outcome. Read the callers first. When no failure can be named, the finding is 🟡 at most.
- **🔴 means a broken recorded standard, broken behaviour, or a vulnerability.** One tied to a standard names the knowledge-base page and line it breaks, so it can be checked against the standard. Everything else is 🟡 or lower.
- An unrecorded standard is reported as unrecorded, never invented, with the `/baozi-knowledge` command that would record it.
- No step changes code. The command ends after step 11. It never starts `/baozi-fix-review`, `/baozi-test`, or a fix itself, in any mode or round. The user runs the command the `→ Next:` line names, and in a `baozi-conductor` flow the conductor sends the repair to the coder.
- Resolve build questions from **Answered up front** in `plan.md`. A changed spec ends with `→ Next: /baozi-plan` without another build-stage question. The round 3 🔴 choice stays a stop for the user.
- Nobody edits the review page by hand. `review-html.sh` writes it again from `review.md` and `review-brief.md`.

## Output shape

    Skills run: code-review · security-review · spec · standards
    Reviewer: baozi-reviewer
    Review mode: wide (data: a model, repository, migration, or SQL changed)
    Mode: delta since 3f2a9c1 · 4 carried · 1 new
    Code-review level: high (order schema migration)

    🔴 2  🟡 5  🟢 3

    ## 🔴 Blocking
    - [ ] (security-review) src/api/order/cancel.ts:42: no authorization check on a state change, so any signed-in user can cancel another user's order
    - [ ] (code-review) migrations/20260731.sql:8: drops orders.legacy_ref with no rollback, so a failed deploy cannot restore the column's data

    Standards not recorded: CONVENTIONS.md → /baozi-knowledge conventions

    Not checked: the callers of OrderDto in src/generated/orders.ts, which is generated code

    Rollout review: confirm the backup can restore orders.legacy_ref before running the migration.

    Page: docs/review/2026-07-31-cancel-order.html

    → Next: /baozi-fix-review

Adapted from the code-review skill in mattpocock/skills, upstream commit 5863806 (MIT License, © 2026 Matt Pocock). The Spec and Standards axes and the smell baseline come from it.
