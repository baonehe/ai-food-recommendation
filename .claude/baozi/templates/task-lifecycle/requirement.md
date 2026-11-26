# {{SLUG}}

> [!NOTE] Draft
> Created `{{DATE}}` · Updated `{{DATE}}` · Kind `` · Risk ``

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, set by `task-approve.sh`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /baozi-task picked, such as feature, fix, or refactor.
     /baozi-plan copies it into plan.md. -->

<!-- To pause this task, add a line here that starts with "On hold:" and gives
     the reason. task-list.sh then reports it as on-hold. Delete the line to
     resume. -->

<!-- A task that must wait for other task summaries has one line:
     Blocked by: <task-name>, <task-name>
     task-list.sh keeps it blocked until every named task has summary.md.
     Keep this as text when syncing to Plane. -->

<!-- A task started from a bug in Plane has a line here that starts with
     "Source:" and gives the identifier, such as AIPER-12. Write it as a line
     of its own with nothing after the identifier, because intake-check.sh
     finds the task by that whole line. -->

## What the client asked for
<!-- Their words, as literally as possible. Do not clean it up here. -->

## What this actually means
<!-- Your restatement after asking questions. This is the version that counts. -->

## Acceptance criteria
<!-- Each one must be checkable by someone who did not write the code.
     "Works well" is not a criterion. "Export of 10k rows finishes under
     30s and opens in Excel 2016" is. Include at least one criterion on how
     the change fails, such as "a save the server refuses shows an error and
     never Saved", because the live step of /baozi-build drives a failure
     case for each feature. -->

- [ ]

## Out of scope
<!-- What the client might assume is included but is not.
     Write this down now, not during the argument later. -->

## Open questions
<!-- Anything still unanswered. A task can be planned with open questions
     as long as they are visible. -->

## Questions asked
<!-- Each question /baozi-task asked before writing this, and the answer, one
     per line. requirement-gate.sh refuses an empty section, because a
     requirement nobody asked about is a guess. -->

## Recorded rules checked
<!-- Each domain/ page read for this request, the rule in it that applies,
     and whether the request conflicts with it. Write `None:` and the reason
     when no page applies. requirement-gate.sh refuses an empty section. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
