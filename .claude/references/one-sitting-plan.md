# One-sitting plan

`/baozi-task` drafts the plan in the same sitting as the requirement for a task of Kind `fix`, `feature`, or `refactor`. The `In /baozi-task` section of each of those playbooks points here.

## Steps

1. Get the Draft plan. For `fix`, step 6 of `/baozi-task` runs `sh .claude/scripts/task-new.sh --kind fix . <slug>`, which writes a Draft plan with Kind `fix`. For `feature` and `refactor`, after step 7 run `sh .claude/scripts/task-doc.sh --keep RISK --keep REQUIREMENT . <task-name> plan`.
2. Fill `plan.md` as `/baozi-plan` steps 5 and 8 describe, and for `feature` and `refactor` step 6 too.
3. For `feature` and `refactor`, run `sh .claude/scripts/task-size.sh . <task-name>`, which step 8 of `/baozi-task` reads.
4. For `fix`, step 8 of `/baozi-task` shows both files, takes one yes for both, applies the approval order below, and ends with `→ Next: /baozi-implement`. For `feature` and `refactor`, step 8 of `/baozi-task` decides what the yes covers.

## Approval order

`/baozi-hotfix` step 7 and `/baozi-task` step 8 apply this order when one approval covers both the requirement and its plan:

Run `sh .claude/scripts/task-approve.sh both . <task-name>`. When the caller names an autonomy level, pass `--by trusted` or `--by continuous` before `both`. The script agrees the requirement before it approves the plan and runs both gates. A `baozi-conductor` that runs as a subagent hands this approval back, as What stops the flow in `.claude/skills/baozi-help/conduct.md` says. On exit 1, both files stay Draft. Fix what the gate names and ask again.

## Related

- [The task command](../skills/baozi-task/SKILL.md)
- [The plan command](../skills/baozi-plan/SKILL.md)
- [The hotfix command](../skills/baozi-hotfix/SKILL.md)
