---
name: b-batch
description: Run several planned tasks to merge-ready MRs at once, each in its own Orca worktree and session
argument-hint: "<start|status|resume|pause|cancel|revoke|stop|clean> [args]"
disable-model-invocation: true
---

# `/b-batch <start|status|resume|pause|cancel|revoke|stop|clean> [args]`

Takes 2 to 10 planned tasks to MRs that are ready to merge. Each task gets its own branch, Orca worktree, and agent session in an Orca terminal. A supervisor in its own Orca terminal decides what each task needs next with `batch-next.sh` and prompts that task's session with `/b-run-task`. The user merges. Read the subcommand from `$ARGUMENTS`. With no batch id given, use the last id `sh .claude/scripts/batch-store.sh list .` prints.

## `start <task>... [--target <branch>] [--limit <n>] [--dry-run]`

1. Run `sh .claude/scripts/batch-runner.sh init --dry-run . preview <target or -> <limit or -> <task>...`. It runs `batch-preflight.sh`, which checks Orca, `jq`, the branch prefix, the provider login, the target, the test command, and for each task its plan, the knowledge base, and a free branch. Then it prints the target's head, the limit, each branch, and each wait (scope overlap or a `Blocked by` prerequisite), and creates nothing. Show its output. When it exits non-zero, name each `fail` row with its detail and stop. Run no `orca` command first.
2. With `--dry-run`, stop here. Nothing was created, pushed, or published.
3. Print the authorization block below, filled in, and ask for one yes. Settings come from `.claude/batch.yml`, or `.claude/templates/batch.yml` when the project has none. Name every flag the user gave.

   ```text
   Batch of <n> tasks, at most <limit> sessions at once
   Repository: <origin URL> (<provider>)
   Target branch: <target>
   Branches: <prefix><task> for each task

   Each task's session may, without asking again:
     commit to its own branch
     push that branch, never with force
     create or update one MR for that branch
     rerun a failed CI job once

   Still the user's call, recorded as a question in the batch report:
     a scope change, a test waiver, a disputed review finding,
     a change to a requirement or plan, a knowledge-base patch
   Never done: merge, approve, force push, deploy

   A new worktree may stop at Claude Code's trust prompt. Answer it
   in that task's Orca terminal; the report shows which one is waiting.
   ```

4. On yes, pick the id `<today>-<n>`, with `<n>` one more than the batches already listed for today. Run `sh .claude/scripts/batch-runner.sh init . <id> <target or -> <limit or -> <task>...`. If it exits non-zero, print its output verbatim and stop. It prints the batch directory.
5. Record the authorization with `sh .claude/scripts/batch-store.sh set <batch-dir> batch "authorized=<the tasks, space separated>" "authorized_at=<now>"`. `batch-push.sh` refuses to push a task this list does not name. The store records it once, and from then on it only shrinks, through `revoke`.
6. Run `sh .claude/scripts/batch-orca.sh supervisor <batch-dir>`. Report the batch id, the supervisor's terminal handle, and every task that waits for another, from `sh .claude/scripts/batch-store.sh get <batch-dir> <task> after`.

## `status [batch-id]`

Print `sh .claude/scripts/batch-runner.sh report <batch-dir>` as it comes. Then say whether a supervisor still runs: `<batch-dir>/lock/pid` names a live process.

## `resume [batch-id] [task]`

1. With a task, read its block with `sh .claude/scripts/batch-store.sh get <batch-dir> <task> blocked`. Show it. When it starts with `question:`, ask the user for the answer here and record both with `sh .claude/scripts/batch-store.sh set <batch-dir> <task> "question=<the question>" "answer=<the answer>"`. For any other block, ask what the user changed to clear it, and record that as the answer.
2. Run `sh .claude/scripts/batch-store.sh resume <batch-dir> <task>`. It clears the block and gives the task a fresh repair budget.
3. With or without a task, start the supervisor again with `sh .claude/scripts/batch-orca.sh supervisor <batch-dir>` when no supervisor runs.

## `pause [batch-id] <task>`

1. Run `sh .claude/scripts/batch-store.sh pause <batch-dir> <task>`. The supervisor prompts the task no further, and `batch-push.sh` refuses it.
2. When `sh .claude/scripts/batch-orca.sh status <batch-dir> <task>` prints `working`, run `sh .claude/scripts/batch-orca.sh stop <batch-dir> <task>`. It ends the session's turn and keeps the session, the worktree, and the branch. Say that a turn was in flight, and that a push or MR it finished before the stop stays. The report shows it as `stopping after <action>`.
3. `resume [batch-id] <task>` lifts the pause.

## `cancel [batch-id] <task>`

1. Run `sh .claude/scripts/batch-store.sh cancel <batch-dir> <task>`. The task's stage becomes `cancelled`, which is final. The supervisor never prompts it again, `batch-push.sh` refuses it, and `resume` does not reopen it.
2. Stop a working turn as `pause` step 2 does.
3. Keep the worktree, the branch, and any MR. `clean` never removes a cancelled task's worktree. Closing the MR is the user's call.

## `revoke [batch-id] <task>`

Run `sh .claude/scripts/batch-store.sh revoke <batch-dir> <task>`. The task's next push is refused, while its session may go on working locally. A revoked task cannot be authorized again in this batch; a new batch is the way back.

## `stop [batch-id]`

Run `sh .claude/scripts/batch-runner.sh stop <batch-dir>`. The supervisor exits after its current tick. Sessions, worktrees, and branches stay as they are.

## `clean [batch-id]`

For each task, read its `worktree` and `stage`. Remove a worktree only when its task is `merged`, `git -C <worktree> status --porcelain` prints nothing, and the branch has no commit missing from its remote. Close its terminals with `orca terminal close --worktree path:<worktree> --all`, then run `git worktree remove <worktree>` without `--force`. Never use `orca worktree rm`, because it deletes a merged branch. Keep every other worktree and say why. Never delete a branch.

## Rules

- Never answer a session's question yourself. A question reaches the user through the report, and `resume` takes the answer.
- Never merge, approve, or force push, and never widen the recorded authorization. A change to it needs a new batch.
- A task blocked by the supervisor stays blocked until the user resumes it. Never resume one on the user's behalf.
- Never write inside `.claude/`.

## Output shape

```text
Batch 2026-10-15-1 · target main @ 1a2b3c4 · limit 5

| Task | Stage | MR | Verified | Reason |
| --- | --- | --- | --- | --- |
| 2026-10-15-export-excel | ready | https://gitlab.example/app/-/merge_requests/412 | 9f8e7d6 | MR 412 verified at 9f8e7d6 |
| 2026-10-15-fix-login | waiting_approval | https://gitlab.example/app/-/merge_requests/413 | - | required approvals missing on MR 413 |
| 2026-10-15-audit-log | blocked | - | - | question: Add src/db/pool.ts to the scope? |

**Decisions**

- 2026-10-15-audit-log: Add src/db/pool.ts to the scope?
  - Option 1: Yes, the pool size is part of this change
  - Option 2: No, split it into its own task
  - Diff: src/db/audit.ts | 42 +++++; 1 file changed, 42 insertions(+)

Supervisor: running in terminal term_5c1e0a
→ Next: /b-batch resume 2026-10-15-1 2026-10-15-audit-log
```
