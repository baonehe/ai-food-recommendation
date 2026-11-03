# Plan for {{SLUG}}

> [!NOTE] Draft
> Created `{{DATE}}` · Updated `{{DATE}}` · Kind `{{KIND}}` · Requirement `{{REQUIREMENT}}`

<!-- Status: Draft until the user approves it · Approved once they do ·
     Superseded when /b-plan renames this file to plan.vN.md and writes a new one.
     Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity.
     Requirement: what `plan-gate.sh --requirement-sum` printed for the
     requirement this plan answers. Once requirement.md changes, plan-gate.sh
     refuses the plan until /b-plan plans it again.
     Approved by: absent unless /b-task or /b-plan approved the plan without
     asking. It is `trusted` for a trivial or small plan at the trusted level,
     and `continuous` for a plan of a task a map approved for a continuous
     run links. plan-gate.sh refuses `trusted` unless autonomy-level.sh and
     task-size.sh agree, and `continuous` unless autonomy-level.sh and
     continuous-approval.sh agree.
     Checked against code: absent until /b-implement checks a plan 2 or
     more days old against the code. plan-age.sh counts it with Updated,
     the later date winning, and plan-gate.sh refuses a plan whose
     latest date is 2 or more days back. -->

## Options considered

### Option A: `<name>`
<!-- Approach, then what it costs. -->

### Option B: `<name>`
<!-- Approach, then what it costs. -->

### Recommendation
<!-- Which, and the single reason that decides it. -->

## Breakdown
<!-- Ordered. Each item independently checkable. -->

1.

## Files to touch

<!-- scope:begin -->
<!-- scope:end -->

## Patterns to mirror
<!-- Code this change should look like, one line each, as
     `path:start-end`, then what to copy from it: naming, error handling, a
     test's setup. /b-implement re-reads each before writing. For work with
     nothing comparable in the codebase, write `None:` and the reason.
     plan-gate.sh refuses the plan while this is empty. -->

## Blast radius
<!-- What outside the file list depends on what this plan changes, and how
     each dependent was checked: callers of a changed function, readers of a
     changed format, type, or config default. When the scope touches code
     others depend on, this is the blast-radius skill's result. When nothing
     outside the scope depends on it, write `None:` and the reason.
     plan-gate.sh refuses the plan while this is empty. -->

## Answered up front

- Unused code:
- Tests:
- Base:
- Questions the build may raise:

## Test seams
<!-- Each line names a test seam, what it catches, and what it misses.
     Prefer the highest seam the code already has. -->

## Replaced tests
<!-- Refactor only when the planned run count may fall below Baseline. The user
     approves each deletion and its existing interface test here, one per line:
     - Waived: path/old.test.ts::case -> path/interface.test.ts::case
     test-gate.sh checks the replacement test file exists. Empty otherwise. -->

## Measurement
<!-- Only when Kind is perf: the command that measures the slowness, what
     number it prints, and the number it must reach. /b-test runs it on the
     base commit and on the branch. plan-gate.sh refuses a perf plan while
     this is empty. Leave it empty otherwise. -->

## Screens
<!-- Only when Kind is visual-parity: one line per screen that must look the
     same after the change, with its viewport size, such as
     `- /checkout at 1280x800`. /b-test captures each on the base commit and
     on the branch. plan-gate.sh refuses a visual-parity plan while this is
     empty. Leave it empty otherwise. -->

## Features to verify
<!-- Only when the project has a verification skill and a feature entry in
     knowledge-base/features/ covers something this change touches: one line
     per feature, as `- `<name>``, the entry's file name without .md.
     /b-test drives each one on the running app, with at least one success
     case and one failure case, and test-gate.sh refuses a feature that lacks
     a passing row for either. Leave it empty when the project has no
     verification skill. -->

## Agents
<!-- The agents this task runs with, one `- <role> <mode>` line each, in
     order. Roles: session · coder · tester · reviewer · shipper. Modes:
     tab · pane · subagent. Each role appears once at most. Leave it empty
     for one session in one tab. A `subagent` row must be the only row:
     that session dispatches the bao-* roles itself. plan-gate.sh refuses
     any other line. batch-orca.sh starts one agent per tab or pane row.
     A subagent row starts one session. -->

## Why one task
<!-- Only when the file list is longer than `Max files per task` in
     CONVENTIONS.md (15 when that is blank): why this cannot be split into
     smaller tasks. plan-gate.sh refuses the plan without it. Leave it empty
     otherwise. -->

## Risks
<!-- What could break that is not in the file list above. -->

## Rollback
<!-- If this turns out wrong after merge, how is it undone? -->
