---
name: b-review
description: Review the current change against this project's own standards
argument-hint: "[task-name]"
---

# /b-review [task-name]

Reviews the named task, or the newest `tested` or `implementing` entry.

## Steps

1. Invoke the `requesting-code-review` skill (Skill tool). Its reviewer template and its Critical, Important, and Minor labels do not apply here. Steps 5 to 9 define how to review and the 🔴 🟡 🟢 output.
2. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest `tested` or `implementing` entry from `sh .claude/scripts/task-list.sh .`, or a `reviewed` entry whose next step is `/b-review`. If there is none, say so and point at `/b-implement`.
3. Run `sh .claude/scripts/diff-scope.sh . <task-name>`. The task name lets it diff from the commit `progress.md` records as `Started at` when the branch has no base of its own, such as work committed straight on `main`. If it exits 3, use `Base` under **Answered up front** in the approved plan with `sh .claude/scripts/base-ref.sh --set . <branch>`, then run the command again. If that ref no longer exists, end with `→ Next: /b-plan`. Never write a `task:n-a` review on exit 3, because a missing base is not an empty diff. If it exits 0 and prints nothing, copy `.claude/templates/task-lifecycle/review.md` into the task folder, substituting `{{SLUG}}`, `{{DATE}}`, `{{SKILLS}}` (`none`), `{{REVIEWER}}` (`none`), and `{{COMMIT}}` (`git rev-parse HEAD`), then replace its body below the header with `<!-- task:n-a -->` and one line saying why (nothing changed since the task was last touched). Report that and end with `→ Next: /b-ship`. Otherwise run `sh .claude/scripts/scope-check.sh . <task-name>`, which compares every commit since the task started, plus uncommitted work, with the plan's scope. Record an allowed test path under **Scope changes** in `progress.md`. If it exits 1, revert any out-of-scope non-test path, log it under **Scope changes**, and end with `→ Next: /b-plan`.
4. Dispatch the `bao-reviewer` agent (Agent tool) to run steps 5 to 9 for this task, under the Rules below, so the review runs in a context that did not write the code. Give it the task name, the path of this file, and the task's `requirement.md`; ask it to review the change against that requirement and return the counts, the 🔴 findings, and the **Standards not recorded** lines. Relay what it returns without regrading it. When this session is already `bao-reviewer`, run the steps yourself. If the Agent tool is unavailable, say so, run them yourself, and write `self` as the Reviewer so the review records that the author's own session graded it.
5. Run `sh .claude/scripts/skill-select.sh . <task-name>` and read each selected skill file in full.
6. Run `sh .claude/scripts/review-refs.sh . <domain...>` with every selected skill. Each line it prints names a skill and a page from its `knowledge-refs` that is missing or still contains `kb:unfilled`. List every such page under **Standards not recorded** and apply that skill in degraded mode: report only inconsistency within the diff itself. Read every other page in each skill's `knowledge-refs`.
7. Run `sh .claude/scripts/review-delta.sh . <task-name>`. The first field of its output is the mode and the second is the base commit. Read `git diff <base>..HEAD` for committed work, plus plain `git diff` for uncommitted work. In `full` mode the base is the one `base-ref.sh` gives, and the whole change is the diff. In `delta` mode the base is the `Commit` the last round recorded, and the diff is only what changed since it. A review in `delta` mode is Round 2 or later.
8. Read the lint and format check commands from `operations/commands.md`. Work through each skill's questions against the diff. Skip a finding whose exact invariant a named check already enforces, and cite that check instead. Grade every other finding 🔴, 🟡, or 🟢 using the skill's own sections. Then merge findings that point at the same `file:line`, or at the same lines in other words, into one. Keep the strictest grade and the domain of the skill that set it, and name the other domains in the finding's text.
   - In `delta` mode, put each skill's questions to the diff from step 7 only. The `comments` domain, `review-refs.sh` in step 6, and `scope-check.sh` in step 3 still run on the whole change.
   - The `comments` domain runs on every review. It reads every comment the change added through `comment-check.sh --list`, and a comment that describes the code instead of a decision is a 🔴 finding.
9. Write `review.md` from `.claude/templates/task-lifecycle/review.md`, substituting `{{SLUG}}`, `{{DATE}}`, `{{SKILLS}}` (the selected skills joined by ` · `), `{{REVIEWER}}` (`bao-reviewer`, or `self` per step 4), and `{{ROUND}}` (1, or one more than the Round in the `review.md` this run replaces, where a file with no Round counts as 1), and `{{COMMIT}}` (`git rev-parse HEAD`). Every finding under 🔴, 🟡, and 🟢 is a markdown task-list item, prefixed with the domain, which is the skill name, in parentheses: `- [ ] (domain) file:line: finding`, unticked while open, `- [x] (domain) file:line: finding` once resolved. The domain prefix is what `/b-learn` reads to attribute findings by skill. Then run `sh .claude/scripts/review-gate.sh . <task-name>`. Exit 3 means the review is malformed: a finding in any other form, a domain the Skills header does not list, no Reviewer, or a page from step 6 missing under **Standards not recorded**. Fix `review.md` until the gate no longer exits 3.
    - In `delta` mode, first copy every finding from the `review.md` this run replaces into the new one, under the same grade, with its domain, checkbox, and any marker. For each open finding whose file `sh .claude/scripts/review-delta.sh . <task-name> --paths` lists, read the code again. Update the line number if it moved, and tick the finding with `· fixed in round <n>`, where `<n>` is this round, when the change fixed it. New findings come only from the diff in step 7.
10. **Verify each open 🔴**, in this session, once the reviewer has returned. For each one, dispatch a fresh agent (Agent tool), all of them at once, with the finding, the path of `review.md`, and the base commit from step 7. Its one job is to decide whether the finding is real. It may refute a finding only by showing, at a `file:line`, the code that makes the named failure impossible. When it is unsure or cannot check, the finding stands, and so does a finding whose verifier errors or returns nothing. Tick each refuted finding and append `· false positive: <the verifier's reason>`. Then run `sh .claude/scripts/review-gate.sh . <task-name>` again. If the Agent tool is unavailable, skip this step and say the 🔴 findings are unverified.
11. Run `sh .claude/scripts/review-html.sh . <task-name>` and keep the path it prints. A non-zero exit goes into the report and does not stop this command, because the page is a view and `review.md` holds the review.
12. Report the mode, the number of findings carried over from the last round, the number that are new, the page path, the counts, with how many 🔴 findings the verifiers refuted, and the `Comments:` line of the `comments` domain, and end with:
    - open 🔴 items, Round 1 or 2 → run `sh .claude/scripts/batch-store.sh here .`. When it exits 1, this is not a batch worktree: run the steps of `/b-implement-review-fix`, then `/b-test`, then this command again, all in this session. The chain stops early when `/b-implement-review-fix` leaves a finding to the user or `/b-test` fails, and ends with that command's own Next line. When it exits 0, the supervisor dispatches each step, so end with `→ Next: /b-implement-review-fix`
    - open 🔴 items, Round 3 or more → list them, say that three rounds have not cleared them, and end with `→ Next: ask the user`. The user decides whether to fix again, accept a finding as a false positive, or go back to `/b-plan`
    - none → `→ Next: /b-ship`

## Rules

- **Only report what a skill question actually asks about.** Do not add findings from general taste.
- **A finding needs a location.** No `file:line`, no finding.
- **A 🔴 finding names how it fails.** After the finding, a clause starting `so` names the input or state and the wrong outcome it causes. Read the callers before writing it. When no failure can be named, the finding is 🟡 at most.
- **Zero findings is a valid review.** Never raise a grade to have something to report.
- **A finding needs a domain.** No `(domain)` prefix naming the skill that raised it, no finding.
- **Do not grade on personal preference.** 🔴 means it violates a recorded standard, breaks behaviour, or is a vulnerability. Everything else is 🟡 or lower.
- **A 🔴 tied to a recorded standard names which knowledge-base page and line it violates**, not just the domain, so the finding can be checked against the standard itself, not just trusted.
- When a standard is unrecorded, say so rather than inventing one. Name the `/b-knowledge` command that would record it.
- Do not fix anything here. `/b-review` reports; `/b-implement` fixes.
- **The chain never passes a 🔴 finding.** It stops after round 3 with `→ Next: ask the user`, and never ends with `→ Next: /b-ship` while a 🔴 item is open.
- Resolve build questions from **Answered up front** in `plan.md`. A changed spec ends with `→ Next: /b-plan` without another build-stage question; the round 3 🔴 choice above remains a stop for the user.
- In a batch worktree, every question this command would put to the user goes to `sh .claude/scripts/batch-store.sh ask . "<the question>"` instead. When it exits 0, the batch report now carries the question. Stop there and leave the step unfinished. When it exits 1, this is not a batch run, so ask the user as the step says.
- `/b-review-panel` is a workflow that runs this review with one reviewer per domain. `/b-review` never starts it.
- Never write inside `.claude/`.
- Nobody edits the review page by hand. `review-html.sh` writes it again from `review.md`.
- **A run always writes `review.md`, even a `task:n-a` one.** An absent file must always mean nobody ran `/b-review`, never that it was skipped.

## Output shape

    Skills run: correctness · convention · design · data · security
    Reviewer: bao-reviewer
    Mode: delta since 3f2a9c1 · 4 carried · 1 new

    🔴 2  🟡 5  🟢 3

    ## 🔴 Blocking
    - [ ] (security) src/api/order/cancel.ts:42: no authorization check on a state change, so any signed-in user can cancel another user's order
    - [ ] (data) migrations/20260731.sql:8: drops orders.legacy_ref with no rollback, so a failed deploy cannot restore the column's data

    Standards not recorded: CONVENTIONS.md → /b-knowledge conventions

    Page: docs/review/2026-07-31-cancel-order.html

    → Next: /b-implement-review-fix
