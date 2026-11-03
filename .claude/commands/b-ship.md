---
name: b-ship
description: Test, check the handover list, draft the PR, and propose knowledge-base updates
argument-hint: "[task-name]"
---

# /b-ship [task-name]

Ships the named task, or the newest `reviewed` entry.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest `reviewed` entry from `sh .claude/scripts/task-list.sh .`. If there is none, say so and point at `/b-review`.
2. Run `sh .claude/scripts/review-gate.sh . <task-name>`, then `sh .claude/scripts/scope-check.sh . <task-name>`. If the review gate fails, print its output verbatim and stop. Record an allowed test path under **Scope changes** in `progress.md`. If scope fails, revert an out-of-scope non-test path, log it, and end with `→ Next: /b-plan`.
3. Run `sh .claude/scripts/test-gate.sh . <task-name>`. If it exits 1, print its output verbatim, **stop**, and end with `→ Next: /b-test`. If it exits 3, use `Base` under **Answered up front** in the approved plan with `sh .claude/scripts/base-ref.sh --set . <branch>` and run the command again. If that ref no longer exists, end with `→ Next: /b-plan`.
4. Read the task's `requirement.md` and `plan.md`: take the requirement and its acceptance criteria from `requirement.md`, and the rollback plan from `plan.md`. Read `GLOSSARY.md` when it exists. When it holds term entries, use those terms throughout every `summary.md` section that `/b-publish` copies into the MR body. When it holds no term entry, skip this rule without comment.
5. Read the test command from `operations/commands.md` and run it. **If it fails: stop.** Show the failing output, write no `summary.md`, and end with `→ Next: /b-implement`. If `test-report.md` has a `Waived:` line, skip this step.
6. Walk the **Handover checklist** in `TESTING.md` row by row. Write `Not verified` for every row you cannot verify yourself, with the missing evidence, and carry it into `summary.md`.
7. **Drift detection.** Run `sh .claude/scripts/diff-scope.sh . <task-name>`. If it exits 3, use `Base` under **Answered up front** in the approved plan with `sh .claude/scripts/base-ref.sh --set . <branch>` and run the command again. If that ref no longer exists, end with `→ Next: /b-plan`. Otherwise, from this diff, draft the two-or-three-sentence **What changed** summary for the reviewer. It may include one compact sketch when that makes the change easier to review: pseudocode, a call tree, a component tree, a file tree, Mermaid, or a diff of one of them. With no fitting sketch, keep the two or three sentences. Then, for each changed path, check whether the change contradicts or outgrows a knowledge-base page:
   - new or changed business rule → `domain/`
   - schema change that alters what a table means → `data-model/` entry
   - new endpoint behaviour → `api/`
   - new pattern that future code should follow → `CONVENTIONS.md`
   - new environment variable or command → `operations/`
   - a decision that is hard to reverse, surprising without context, and has a real trade-off → `decisions/` as an ADR
   - a problem that cost time to diagnose → `troubleshooting/`
   - a new or sharpened project term → propose a row or row edit in `GLOSSARY.md`
   - a request the user explicitly declined for a lasting reason → propose a row in optional `DECLINED.md`
   Report only real gaps. An empty list is a valid and common result.
8. **Broken pointers.** Run `sh .claude/scripts/kb-pointer-check.sh .`. Each line it prints is a `Source:` pointer whose file moved or no longer exists. Treat each as a gap too. Propose the new path when the diff shows where the file went; otherwise record the pointer as unverified.
9. For each gap, write the exact proposed patch under **Knowledge base updates** in `summary.md` and mark it deferred. Do not ask or apply a knowledge-base patch in `/b-ship`; a later `/b-knowledge` run handles approval.
10. Run `sh .claude/scripts/kb-dashboard.sh .` if anything was written.
11. Invoke the `verification-before-completion` skill (Skill tool) before writing `summary.md`. Every claim in it must be backed by a command actually run, not assumed.
12. Write `summary.md` from `.claude/templates/task-lifecycle/summary.md`, substituting `{{SLUG}}` and `{{DATE}}`, and fill every section. When `progress.md` holds a `Correct hypothesis:` line under **Debug**, copy it word for word under **What changed**, which `/b-publish` includes in the MR. Under **Evidence**, copy each kind that `test-report.md` holds: Base run, Measurement with both Before and After, Visual diff or a before-and-after screenshot pair, and Live check. Do not add a label for an absent kind. Write `None recorded.` when none is present. Under **Merge danger**, copy **Blast radius** from `plan.md`, including `None` when that is what the plan records. Open **Rollback** with `One-way.` or `Two-way.`, then copy the rollback plan. A revert alone is two-way. A migration, deleted data, or a changed public contract is one-way. Under **Decisions made without asking**, copy the lines from that section of `progress.md`, or write `None.` when it holds none. If `test-report.md` has a `Waived:` line, copy it under **Tests** word for word. Under **Tests**, also name what was not tested and why. Under **Deployment**, list each new environment variable and each command a deployer must run, with their order, from the diff and `operations/`, or write `None.`. Under **Open items**, write one line for each unticked 🟡 or 🟢 finding in `review.md`, each Handover row marked `Not verified`, and anything else this run found still open. Write `- Danger: <item>` when it can break after the merge, and `- Test Result: <item>` when it was not tested or not verified. Write `None.` when there are no open items. Then run `sh .claude/scripts/summary-check.sh . <task-name>` and fix `summary.md` until it exits 0.
13. Build the PR title and body from `summary.md` the way `/b-publish` step 6 builds them, then pass them through the `bao-humanize` skill (Skill tool) in embedded mode. Print the result for the user to copy, then end with `→ Next: /b-learn`, or, when `sh .claude/scripts/task-size.sh . <task-name>` prints `trivial` or `small`, with `→ Next: /b-task. /b-learn is optional for a task this size`. If `test-report.md` has a `Waived:` line, copy it into the PR body word for word, so the reviewer sees that the task shipped without tests and why.

## Rules

- **Never merge, push, deploy, or create a PR.** Draft the text and stop. `/b-publish` pushes and opens the MR, and only after the user authorized it.
- **Never write to `knowledge-base/` without explicit approval**, one patch at a time. `/b-ship` defers every knowledge-base patch for `/b-knowledge`.
- Do not tick an acceptance criterion without evidence. "Looks right" is not evidence. Write each criterion as `- [x] <criterion> · Evidence: <test name, command output, or path>`, one line per criterion in `requirement.md`. `summary-check.sh` refuses a missing line, an unticked one, and one without `Evidence:`.
- If the test command is not recorded in `operations/commands.md` and `test-report.md` has no `Waived:` line, stop and point at `/b-knowledge operations`. Do not guess it.
- In a batch worktree, every question this command would put to the user goes to `sh .claude/scripts/batch-store.sh ask . "<the question>"` instead. When it exits 0, the batch report now carries the question. Stop there and leave the step unfinished. When it exits 1, this is not a batch run, so ask the user as the step says.
- Never write inside `.claude/`.

## Output shape

    Tests: 24 passed (npm test)
    Handover checklist: 6/6

    Comparing the diff against knowledge-base found 3 possible gaps:
      1. src/services/order.ts  → domain/order-management.md New order state "PENDING_ACCOUNTING" is undocumented.
      2. migrations/20260731_*.sql → data-model/orders.md orders.approved_by is null until accounting signs off; nothing records that.
      3. src/api/order/cancel.ts → api/order/cancel-order.md Rule "cancel after 24h needs accounting approval" is recorded nowhere.

    1 broken pointer:
      knowledge-base/api/common/error-codes.md:12 → src/errors/codes.ts (moved to src/errors/index.ts in this diff)

    Knowledge-base patches: deferred to /b-knowledge
