# One-sitting plan

`/b-task` drafts the plan in the same sitting as the requirement for a task of Kind `fix`, `feature`, or `refactor`. The `In /b-task` section of each of those playbooks points here.

## Steps

1. Get the Draft plan. For `fix`, step 6 of `/b-task` runs `sh .claude/scripts/task-new.sh --kind fix . <slug>`, which writes a Draft plan with Kind `fix`. For `feature` and `refactor`, after step 7 copy `.claude/templates/task-lifecycle/plan.md` into the task folder, substituting `{{SLUG}}`, `{{DATE}}`, and `{{KIND}}`, and leave `{{REQUIREMENT}}` for step 8.
2. Fill `plan.md` as `/b-plan` steps 5 and 8 describe, and for `feature` and `refactor` step 6 too.
3. For `feature` and `refactor`, run `sh .claude/scripts/task-size.sh . <task-name>`, which step 8 of `/b-task` reads.
4. For `fix`, step 8 of `/b-task` shows both files and takes one yes for both, as `/b-hotfix` step 7 does, then ends with `→ Next: /b-implement`. For `feature` and `refactor`, step 8 of `/b-task` decides what the yes covers.

## Related

- [The task command](../commands/b-task.md)
- [The plan command](../commands/b-plan.md)
