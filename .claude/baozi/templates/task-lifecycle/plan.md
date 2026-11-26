# Plan for {{SLUG}}

> [!NOTE] Draft
> Created `{{DATE}}` · Updated `{{DATE}}` · Kind `{{KIND}}` · Risk `{{RISK}}` · Requirement `{{REQUIREMENT}}`

<!-- Status: Draft until the user approves it · Approved once they do ·
     Superseded when /baozi-plan renames this file to plan.vN.md and writes a new one.
     Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity.
     Requirement: what `plan-gate.sh --requirement-sum` printed for the
     requirement this plan answers. Once requirement.md changes, plan-gate.sh
     refuses the plan until /baozi-plan plans it again.
     Approved by: absent unless /baozi-task or /baozi-plan approved the plan without
     asking. It is `trusted` for a trivial or small plan at the trusted level,
     and `continuous` for a plan of a task a map approved for a continuous
     run links. plan-gate.sh refuses `trusted` unless autonomy-level.sh and
     task-size.sh agree, and `continuous` unless autonomy-level.sh and
     continuous-approval.sh agree. -->

## Agreed scope
<!-- What the user agreed to in /baozi-plan step 5, before any plan text:
     the files, the behavior in scope, and the behavior out of scope. It
     changes only with the user's new yes. Empty for a plan approved at the
     trusted or continuous level. -->

## Options considered

### Option A: `<name>`
<!-- Approach, then what it costs. -->

### Option B: `<name>`
<!-- Approach, then what it costs. -->

### Recommendation
<!-- Which, and the single reason that decides it. -->

## Breakdown
<!-- Ordered. Each item independently checkable. An item with nothing a test
     can check, such as configuration or documentation, ends with
     `No test: <reason>`, and final-check.sh does not ask for a failing run
     of it. -->

1.

## Files to touch

<!-- scope:begin -->
<!-- scope:end -->

## Patterns to mirror
<!-- One line each: `path:start-end`, then what to copy from it. Or
     `None:` and the reason. plan-gate.sh refuses the plan while this is
     empty. /baozi-plan step 8 says what to list. -->

## Blast radius
<!-- One line per dependent outside the file list, and how it was checked.
     Or `None:` and the reason. plan-gate.sh refuses the plan while this is
     empty. /baozi-plan step 8 says how to find them. -->

## Answered up front

- Tests:
<!-- Use `Waived` with the user's reason when there is no full-suite command.
     Add optional fields only when the task needs them, and fill each field you add.
     `Unused code` is `delete` or `keep`.
     `Base` is the ref `base-ref.sh` prints.
     `Questions the build may raise` has each question with its answer, or `None:` with a reason. -->

## Test seams
<!-- One line per seam: the seam, what it catches, and what it misses.
     /baozi-plan step 8 says which seam to prefer. -->

## Replaced tests
<!-- Refactor only. One line per deleted test, as
     - Waived: path/old.test.ts::case -> path/interface.test.ts::case
     test-gate.sh refuses a run below Baseline unless every deletion is
     here, and checks each replacement test file exists. The In /baozi-plan
     section of ${CLAUDE_PLUGIN_ROOT}/playbooks/refactor.md says when to list one. Empty
     otherwise. -->

## Measurement
<!-- Only when Kind is perf: the command that measures the slowness, what
     number it prints, and the number it must reach. The test step of
     /baozi-build runs it on the base commit and on the branch. plan-gate.sh refuses a perf plan while
     this is empty. Leave it empty otherwise. -->

## Screens
<!-- Only when Kind is visual-parity: one line per screen that must look the
     same after the change, with its viewport size, such as
     `- /checkout at 1280x800`. The test step of /baozi-build captures each on
     the base commit and on the branch. plan-gate.sh refuses a visual-parity plan while this is
     empty. Leave it empty otherwise. -->

## Features to verify
<!-- One line per feature, as `- `<name>``, the file name of its
     wiki/features/ entry without .md. test-gate.sh refuses a
     listed feature that lacks a passing success row or a passing failure
     row. /baozi-plan step 8 says which features to list. Empty otherwise. -->

## Risks
<!-- What could break that is not in the file list above. -->

## Rollback
<!-- If this turns out wrong after merge, how is it undone? -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
