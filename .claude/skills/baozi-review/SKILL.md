---
name: baozi-review
description: Review a task under knowledge-base/tasks/ against this project's recorded standards
argument-hint: "[task-name]"
---

# /baozi-review [task-name]

Reviews the named task, or the newest task whose next step is `/baozi-review`.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-review` prints. If it exits 1, say so and point at `/baozi-implement`.
2. Run `sh .claude/scripts/diff-scope.sh . <task-name>`.
   - **Exit 3, no base.** Follow what it prints, and end with `→ Next: /baozi-plan` when it sends you there. A missing base is not an empty diff, so never write a `task:n-a` review here.
   - **Exit 0, nothing printed.** Run `sh .claude/scripts/task-doc.sh --force --status "[!QUOTE] Not applicable" --n-a "Nothing changed since the task was last touched." . <task-name> review SKILLS=none REVIEWER=none`. Report that and end with `→ Next: /baozi-ship`. A run always writes `review.md`, so an absent file means nobody ran `/baozi-review`.
   - **Otherwise** run `sh .claude/scripts/scope-check.sh . <task-name>`, and handle each path it reports as `.claude/references/scope-check.md` says.
3. Dispatch the `baozi-reviewer` agent (Agent tool) to run steps 4 to 8 under the Rules below, so the review runs in a context that did not write the code. Follow `.claude/references/role-tab.md` first, so a reviewer tab gets the request in place of the Agent tool. Give it the task name, this file's path, and the task's `requirement.md`, and ask for the counts, the 🔴 findings, and the **Standards not recorded** lines. Relay what it returns without regrading it. When this session is `baozi-reviewer`, run the steps yourself. If the Agent tool is unavailable, say so, run them yourself, and write `self` as the Reviewer.
4. Run `sh .claude/scripts/skill-select.sh . <task-name>` and read each selected skill file in full.
5. Run `sh .claude/scripts/review-refs.sh . <domain...>` with every selected skill. Each line it prints names a `knowledge-refs` page that is missing or still holds `kb:unfilled`. List each under **Standards not recorded**, and apply that skill in degraded mode, reporting only inconsistency within the diff. Read every other `knowledge-refs` page.
6. Run `sh .claude/scripts/review-delta.sh . <task-name>`. Its first field is the mode and its second the base. In `full` mode read `git diff <base>..HEAD` for committed work and plain `git diff` for uncommitted work. In `delta` mode, Round 2 or later, read `sh .claude/scripts/review-delta.sh . <task-name> --diff`, which holds only what changed since the last round.
7. Read the lint and format commands in `operations/commands.md`. Work through each skill's questions against the diff. Skip a finding whose invariant a named check already enforces, and cite that check. Grade every other finding 🔴, 🟡, or 🟢 by the skill's own sections. Merge findings on the same `file:line`, or the same lines in other words, into one, keeping the strictest grade and its skill's domain and naming the other domains in the text.
   - In `delta` mode the skill questions see only the step 6 diff. The `comments` domain, `review-refs.sh`, and `scope-check.sh` still cover the whole change.
   - The `comments` domain runs on every review. It reads every comment the change added through `comment-check.sh`, and a comment that describes the code instead of a decision is 🔴.
8. In `delta` mode, keep the old findings as the bullet below describes before running `task-doc.sh`. Run `sh .claude/scripts/task-doc.sh --force . <task-name> review "SKILLS=<selected skills joined by ' · '>" REVIEWER=<baozi-reviewer or self>`. Each finding is a task-list item prefixed with its skill as the domain: `- [ ] (domain) file:line: finding`, ticked as `- [x]` once resolved. `/baozi-learn` reads the domain to attribute findings. Then run `sh .claude/scripts/review-gate.sh . <task-name>`. Exit 3 means `review.md` is malformed: a finding in another form, a domain the Skills header does not list, no Reviewer, or a step 5 page missing under **Standards not recorded**. Fix it until the gate stops exiting 3.
   - In `delta` mode, before running `task-doc.sh`, run `sh .claude/scripts/review-delta.sh . <task-name> --carry` and keep its output. Put those lines under their grade headings in the new report after running `task-doc.sh`. For each open finding in a file `sh .claude/scripts/review-delta.sh . <task-name> --paths` lists, read the code again: run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> move <new-line>` for a finding whose code moved, and run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> fixed` for a fixed finding. Add `--text "<fragment>"` before `fixed` when two findings share the line. New findings come only from the step 6 diff and carry no marker, so the Round of the file that holds them is the round that raised them.
9. **Verify each open 🔴**, in this session, once the reviewer returns. Dispatch one fresh agent per finding, all at once, with the finding, the path of `review.md`, and the step 6 base commit. It decides only whether the finding is real, and may refute it only by showing, at a `file:line`, the code that makes the named failure impossible. When it is unsure, cannot check, errors, or returns nothing, the finding stands. For each refuted finding, run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> fp "<the verifier's reason>"`. Add `--text "<fragment>"` before `fp` when two findings share the line. The script runs `review-gate.sh` after each tick. Without the Agent tool, skip this step and say the 🔴 findings are unverified.
10. Run `sh .claude/scripts/review-html.sh . <task-name>` and keep the path it prints. A non-zero exit goes into the report and does not stop the command, since `review.md` holds the review and the page is only a view of it.
11. Report the mode, the findings carried over and new, the page path, the counts with how many 🔴 the verifiers refuted, and the `comments` domain's `Comments:` line. End with:
    - open 🔴, Round 1 or 2 → run `/baozi-implement-review-fix`, then `/baozi-test`, then this command again, in this session. The chain stops early when `/baozi-implement-review-fix` leaves a finding to the user or `/baozi-test` fails, with that command's own Next line
    - open 🔴, Round 3 or more → list them, say three rounds have not cleared them, and end with `→ Next: ask the user`, who decides whether to fix again, accept a false positive, or go back to `/baozi-plan`. A 🔴 is never passed to `/baozi-ship`
    - none → run `sh .claude/scripts/test-gate.sh . <task-name>`. Its exit 0 ends with `→ Next: /baozi-ship`, exit 1 or 3 ends with `→ Next: /baozi-test` and a line saying the test report does not match the code as it stands, because `/baozi-ship` refuses that report

## Rules

- **Report only what a skill question asks about.** No findings from general taste, and no raised grade to have something to report. Zero findings is a valid review.
- **A finding needs a `file:line` and a `(domain)` prefix.**
- **A 🔴 names how it fails.** After the finding, a clause starting `so` names the input or state and the wrong outcome. Read the callers first. When no failure can be named, the finding is 🟡 at most.
- **🔴 means a broken recorded standard, broken behaviour, or a vulnerability.** One tied to a standard names the knowledge-base page and line it breaks, so it can be checked against the standard. Everything else is 🟡 or lower.
- An unrecorded standard is reported as unrecorded, never invented, with the `/baozi-knowledge` command that would record it.
- Steps 4 to 10 change no code. Fixes happen in `/baozi-implement-review-fix`.
- Resolve build questions from **Answered up front** in `plan.md`. A changed spec ends with `→ Next: /baozi-plan` without another build-stage question. The round 3 🔴 choice stays a stop for the user.
- `/baozi-review-panel` runs this review with one reviewer per domain. `/baozi-review` never starts it.
- Nobody edits the review page by hand. `review-html.sh` writes it again from `review.md`.

## Output shape

    Skills run: correctness · convention · design · data · security
    Reviewer: baozi-reviewer
    Mode: delta since 3f2a9c1 · 4 carried · 1 new

    🔴 2  🟡 5  🟢 3

    ## 🔴 Blocking
    - [ ] (security) src/api/order/cancel.ts:42: no authorization check on a state change, so any signed-in user can cancel another user's order
    - [ ] (data) migrations/20260731.sql:8: drops orders.legacy_ref with no rollback, so a failed deploy cannot restore the column's data

    Standards not recorded: CONVENTIONS.md → /baozi-knowledge conventions

    Page: docs/review/2026-07-31-cancel-order.html

    → Next: /baozi-implement-review-fix
