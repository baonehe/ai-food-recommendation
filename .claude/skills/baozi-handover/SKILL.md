---
name: baozi-handover
description: Test, check the handover list, draft the PR, and propose knowledge-base updates
argument-hint: "[task-name]"
---

# /baozi-handover [task-name]

Ships the named task, or the newest task whose next step is `/baozi-handover`.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-handover` prints. If it exits 1, say so and point at `/baozi-review`.
2. Run `sh .claude/scripts/review-gate.sh . <task-name>`. If it fails, print its output verbatim and stop. Then run `sh .claude/scripts/scope-check.sh . <task-name>`, and handle each path it reports as `.claude/references/scope-check.md` says.
3. Run `sh .claude/scripts/test-gate.sh . <task-name>`. If it exits 1 or 3, print its output verbatim and **stop**. On exit 1, end with `→ Next: /baozi-test`. On exit 3, which means no base ref, follow what `base-ref.sh` printed in that output, as the Rules below say for a missing base.
4. Read the acceptance criteria in `requirement.md` and the rollback plan in `plan.md`. When `GLOSSARY.md` holds term entries, use its terms in every `summary.md` section `/baozi-open-mr` copies into the MR body.
5. Run `sh .claude/scripts/test-command.sh . <task-name>`. On a non-zero exit, print its output and stop. A `Waived:` line in `test-report.md` makes it print nothing, so skip the run. Skip it too when `sh .claude/scripts/task-step.sh . <task-name> test` exits 0, because the user marked the test step skipped. Otherwise run the printed command from the project root. **If it fails, stop.** Show the failing output, write no `summary.md`, and say that the user decides a waiver, recorded as a `Waived:` line in `test-report.md` with their reason, so a failure the environment caused has a path that shows in the PR. End with `→ Next: /baozi-test`, which records the failure and routes it to `/baozi-debug`.
6. Run `sh .claude/scripts/summary-sections.sh . <task-name>`. It prints the required risk sections under `.claude/references/summary-sections.md`. When it prints `## Handover checklist`, walk the **Handover checklist** in `TESTING.md` row by row. Write `Not verified` with the missing evidence for every row you cannot verify, and carry it into `summary.md`.
7. **Drift detection.** Run `sh .claude/scripts/diff-scope.sh . <task-name>`. From the diff, draft the two or three sentences of **What changed** for the reviewer, with at most one compact sketch when it makes the change easier to review: pseudocode, a call tree, a component tree, a file tree, Mermaid, or a diff of one of them. Then check whether each changed path contradicts or outgrows a knowledge-base page:
   - new or changed business rule → `domain/`
   - schema change that alters what a table means → `data-model/` entry
   - new endpoint behaviour → `api/`
   - new pattern that future code should follow → `CONVENTIONS.md`
   - new environment variable or command → `operations/`
   - a decision that is hard to reverse, surprising without context, and has a real trade-off → `decisions/` as an ADR
   - a problem that cost time to diagnose → `troubleshooting/`
   - a new or sharpened project term → a row or row edit in `GLOSSARY.md`
   - a request the user explicitly declined for a lasting reason → a row in optional `DECLINED.md`

   Report only real gaps. An empty list is valid and common.
8. **Broken pointers.** Run `sh .claude/scripts/kb-pointer-check.sh .`. Each line is a `Source:` pointer whose file moved or is gone, and counts as a gap. Propose the new path when the diff shows where the file went; otherwise record the pointer as unverified.
9. Write each gap's exact proposed patch under **Knowledge base updates** in `summary.md`, marked deferred. A later `/baozi-knowledge` run asks for approval and applies it.
10. Run `sh .claude/scripts/kb-dashboard.sh .` if anything was written.
11. Invoke the `verification-before-completion` skill (Skill tool) before writing `summary.md`. Every claim in it is backed by a command actually run.
12. Run `sh .claude/scripts/task-doc.sh . <task-name> summary`. Fill the required sections. Omit **Rollback**, **Merge danger**, or **Handover checklist** when step 6 does not list them:
    - **What changed**: the step 7 text, plus a `Correct hypothesis:` line under **Debug** in `progress.md`, copied word for word.
    - **Evidence**: each kind `test-report.md` holds, of Base run, Measurement with Before and After, Visual diff or a before-and-after screenshot pair, and Live check, with no label for an absent kind, or `None recorded.`
    - **Merge danger**: **Blast radius** from `plan.md`, including `None`.
    - **Rollback**: `One-way.` or `Two-way.`, then the rollback plan. A revert alone is two-way. A migration, deleted data, or a changed public contract is one-way.
    - **Decisions made without asking**: the lines of that section of `progress.md`, or `None.`
    - **Tests**: a `Waived:` line from `test-report.md` word for word, or the reason `task-step.sh . <task-name> test` prints for a skipped test step, and what was not tested and why.
    - **Deployment**: each new environment variable and each command a deployer must run, in order, from the diff and `operations/`, or `None.`
    - **Open items**: one line per unticked 🟡 or 🟢 finding in `review.md`, per Handover row marked `Not verified`, and per anything else still open. Write `- Danger: <item>` when it can break after the merge, `- Test Result: <item>` when it was not tested or not verified, or `None.` Copy each `- Before rollout: <item>` under **Rollout review** in `review.md` as `- Danger: Before rollout, <item>` so it appears in the PR.

    Then run `sh .claude/scripts/summary-check.sh . <task-name>` and fix `summary.md` until it exits 0.
13. Build the PR title and body from `summary.md` the way `/baozi-open-mr` step 6 does, with a `Waived:` line from `test-report.md`, or a skipped test step's reason, copied word for word so the reviewer sees the task shipped without tests and why. Rewrite them against `.claude/rules/writing.md` and print the result for the user to copy. End with `→ Next: /baozi-learn`, or with `→ Next: /baozi-task. /baozi-learn is optional for a task this size` when `sh .claude/scripts/task-size.sh . <task-name>` prints `trivial` or `small`.

## Rules

- **Never merge, push, deploy, or create a PR.** Draft the text and stop. `/baozi-open-mr` pushes and opens the MR, after the user authorized it.
- **Never write to `knowledge-base/` here.** Every patch is deferred for `/baozi-knowledge`, which takes the user's approval one patch at a time.
- Do not tick an acceptance criterion without evidence; "looks right" is not evidence. Write each as `- [x] <criterion> · Evidence: <test name, command output, or path>`, one line per criterion in `requirement.md`. `summary-check.sh` refuses a missing, unticked, or evidence-free line.
- When a script exits 3 because the base is missing, follow what it prints, and end with `→ Next: /baozi-plan` when it sends you there.
- Use the full-suite command in `operations/commands.md` first, then the measured `Tests` command under **Answered up front** in `plan.md`. When neither records one and `test-report.md` has no `Waived:` line, stop and point at `/baozi-knowledge operations`. Never guess it.

## Output shape

    Tests: 24 passed (npm test)
    Handover checklist: 6/6

    Comparing the diff against knowledge-base found 3 possible gaps:
      1. src/services/order.ts  → domain/order-management.md New order state "PENDING_ACCOUNTING" is undocumented.
      2. migrations/20260731_*.sql → data-model/orders.md orders.approved_by is null until accounting signs off; nothing records that.
      3. src/api/order/cancel.ts → api/order/cancel-order.md Rule "cancel after 24h needs accounting approval" is recorded nowhere.

    1 broken pointer:
      knowledge-base/api/common/error-codes.md:12 → src/errors/codes.ts (moved to src/errors/index.ts in this diff)

    Knowledge-base patches: deferred to /baozi-knowledge
