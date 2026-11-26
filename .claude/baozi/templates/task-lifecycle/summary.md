# Summary of {{SLUG}}

> [!NOTE] Draft
> Created `{{DATE}}` · Updated `{{DATE}}` · Kind `{{KIND}}` · Risk `{{RISK}}`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed
<!-- Two or three sentences for the reviewer on the approach, with the main
     technology or library and why it was chosen. One compact sketch may replace
     part of them when it helps: pseudocode, a call tree, a component tree, a
     file tree, Mermaid, or a diff of one of them. Then name the files or
     decisions a reviewer must read closely. For a debugged task, copy
     progress.md's Correct hypothesis line here. -->

## Why
<!-- The requirement's problem in one to three sentences: who is affected and
     what happens if it stays unfixed. Add the task or ticket link when the
     requirement has one. -->

## Acceptance criteria
<!-- Every criterion from requirement.md, one line each, ticked, in the shape
     `- [x] <criterion> · Evidence: <test name, command output, or path>`.
     summary-check.sh counts them against requirement.md. -->

## Tests
<!-- The exact command run and its result, then what was not tested and why,
     or "Nothing left untested." -->

## Evidence
<!-- Copy only the kinds test-report.md holds: Base run, Measurement with Before
     and After, Visual diff or a before-and-after screenshot pair, and Live
     check. Name the exact command or evidence path. Write None recorded when
     the report holds none of them. -->

## Merge danger
<!-- Copy plan.md's Blast radius word for word, including None. -->

## Handover checklist
<!-- From the Handover checklist in TESTING.md, each ticked. -->

## How to check
<!-- summary:optional
     The line `summary-sections.sh --how-to-check <project-dir> <task>` prints,
     unchanged. It says what the reviewer does at this task's risk. An older
     summary.md without this section still passes summary-check.sh. It stays
     out of the MR body. -->

## Decisions made without asking
<!-- The lines from Decisions made without asking in progress.md, or "None."
     when it holds none. -->

## Wiki updates
<!-- Every patch applied, skipped, or deferred, or "none" if there were no
     gaps. Record skipped and deferred ones here so the next task can pick
     them up. -->

## Rollback
<!-- Open with One-way or Two-way, then copy the plan. A revert alone is
     two-way. A migration, deleted data, or a changed public contract is
     one-way. -->

## Deployment
<!-- What must happen for this to run: new environment variables, commands to
     run such as a migration or a package install, and their order. "None."
     when nothing is needed. -->

## After merge
<!-- summary:optional
     What to do once the MR is merged, when the change goes out behind a flag
     or a staged rollout: the step that turns the flag on, the number to watch,
     the sign that means roll back, and the rollback steps, copied from
     plan.md's Rollout when it has one, else its Rollback and Risks, and from
     the Rollout review in review.md.
     Leave it empty when the change needs no follow-up after the merge. Baozi
     turns no flag on and rolls nothing back; this tells the people who do.
     /baozi-open-mr copies it under the Deployment heading of the MR.
     An older summary.md without this section still passes summary-check.sh. -->

## Open items
<!-- Every open item the handover step of /baozi-build found, one line each,
     in the shape
     `- Danger: <item>` for something that can break after the merge, or
     `- Test Result: <item>` for something not tested or not verified.
     "None." when there are none. summary-check.sh refuses any other shape. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
