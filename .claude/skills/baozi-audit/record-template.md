# Case coverage run, {{PROJECT}} ({{PASS}} pass)

> [!NOTE] In progress

Date: {{DATE}} · Baozi version: {{VERSION}} · Auditor: baozi-auditor · Project size: {{SIZE}}

## Grades

<!-- One row per case in catalog.md, in catalog order, each id exactly once.
     A grade is 0, 1, 2, N/A, or not measured. A 0, 1, or 2 needs evidence:
     a file:line on paper, the command typed and what it printed in a run.
     case-audit-score.sh counts a grade with empty evidence as 0, and N/A
     needs its reason in the evidence cell. Write \| for a pipe inside a cell. -->

| ID | Paper | Paper evidence | Run | Run evidence |
| --- | --- | --- | --- | --- |
| A1 | | | | |

## Score

<!-- Derived. sh .claude/scripts/case-audit-score.sh --write <this file>
     replaces everything between the two markers. -->

<!-- score:begin -->
<!-- score:end -->

## Gaps, ranked

<!-- Every case in "Below 2, open", worst first for a downstream project.
     Each one ends as a plan or a written decision to leave it. -->

| ID | What happened | Plan or decision |
| --- | --- | --- |

## Friction no case covers

<!-- Anything the run hit that no catalog case describes. Each item is a
     candidate for a new case. -->

## Session cases for the human

<!-- Run pass only. Every case whose Run column says session, with its How
     to provoke text. The human provokes each one and writes the grade and
     the evidence into the Grades table; the auditor never grades them. -->
