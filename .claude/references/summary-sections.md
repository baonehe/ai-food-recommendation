# Summary risk sections

`summary-sections.sh <project-dir> <task-name>` prints the sections `summary-check.sh` requires for the task's risk.

| Recorded task | Rollback | Merge danger | Handover checklist |
| --- | --- | --- | --- |
| High risk, risky review domain, migration, or config default | Required | Required | Required |
| Missing or unknown kind or risk | Required | Required | Required |
| Docs-only or test-only scope, with a known kind and low or medium risk | Omit | Omit | Omit |
| Investigation, prototype, or quick, with low or medium risk | Omit | Omit | Omit |
| Hotfix that changes production code | Required | Required | Required |
| Other production code, low risk | Required | Omit | Omit |
| Other production code, medium risk | Required | Required | Omit |

The high-risk and unknown rows take priority. A task may omit an optional section. A section it keeps may describe the work or write `None:` with a reason. Every required section must contain an answer.

## Recorded inputs

Kind and Risk are header fields in `plan.md`, `requirement.md`, or `summary.md`, in that order. Any `Risk` of `high` wins, even when another record says `low`. `/baozi-plan` records `low`, `medium`, or `high` in the plan and explains the choice under Risks. A migration or a config default must have high risk even when its filename does not reveal it.

The gate reads the planned scope and the available task diff. It checks risky review domains through `skill-select.sh` and `risky-domains.txt`, and reads the review's Skills field. Migration and config paths also keep all three sections required. Project quick-lane overrides do not lower this risk classification.

Docs-only and test-only scope contains only Markdown, paths under `docs/`, or paths `test-path.sh` accepts. Investigation and prototype produce no project change. Quick work already passes its lane gate. These tasks have no production handover to describe. A hotfix keeps every section because urgency can leave operational work after the code change.

## Decision

Rollback stays required for production code because a local change can still need a revert. Medium risk adds Merge danger because another component depends on the change. High risk keeps the handover checklist because deployment, data recovery, or operator action can remain after merge. Unknown metadata keeps every section so a missing record cannot lower the gate.

## Related

- [Summary gate](../scripts/summary-check.sh)
- [Plan command](../skills/baozi-plan/SKILL.md)
- [Ship command](../skills/baozi-ship/SKILL.md)
