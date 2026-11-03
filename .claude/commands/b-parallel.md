---
name: b-parallel
description: Dispatch two or more independent planned tasks at once, without weakening any existing approval gate
argument-hint: "<task1> <task2> [...]"
disable-model-invocation: true
---

# `/b-parallel <task1> <task2> [...]`

This command starts building and stops there. To take each task through tests, review, an MR, and CI until it is ready to merge, use `/b-batch start`.

## Steps

1. For each given task, run `sh .claude/scripts/task-list.sh .` and confirm it reports state `planned`. Any task that doesn't → stop, name it and its actual state, and point at `/b-plan` or `/b-implement` as appropriate.
2. Run `sh .claude/scripts/scope-overlap.sh . <task1> <task2> [...]`. If it exits non-zero, show its output verbatim and stop. Do not guess which task should go first. That is the user's decision, not this command's.
3. Read `.claude/parallel.yml`. If it does not exist, treat `mode` as `manual`.
4. With **`mode: manual`**, print the confirmed-safe task list and stop. Do nothing else; the user runs `/b-implement` for each task themselves, however they choose to isolate their working copies.
5. With **`mode: subagent`**, dispatch one background agent per task, of type `bao-coder`. The agents share this working tree. Step 2 has ruled out a shared path, and `scope-check.sh` counts a path in another building task's scope as that task's change. Give each agent exactly one instruction: run `/b-implement <task-name>` in this repository, then end with a report under 300 words that gives the files changed, the test command and its result, and what it is blocked on and who must supply it. A blocked agent says what it needs and stops. It does not wait or retry. Do not wait for every agent to finish before reporting back to the user. Each one reports independently when it completes, and you relay each report in that shape. For each dispatched task, append a record to `.parallel/sessions.json` (creating the file and the `.parallel/` directory if they don't exist yet):

   ```json
   {"task": "<task-name>", "mode": "subagent", "identifier": "<agent id or name>", "started": "<current timestamp>"}
   ```

6. With **`mode: orca`**, first run `test -n "${ORCA_TERMINAL_HANDLE:-}"`. If this is false, tell the user this session is not running inside an Orca terminal despite `parallel.yml` requesting Orca dispatch, and fall back to step 4's behavior instead. Do not run any `orca` command when this check fails.

   If the check passes: for each task, open a terminal running the configured `kind` (`orca terminal create --worktree "path:$PWD" --title <task-name> --command <kind> --json`, which returns `handle`). Wait for it with `orca terminal wait --terminal <handle> --for tui-idle --timeout-ms 60000`, and prompt it with `orca terminal send --terminal <handle> --text "/b-implement <task-name>" --enter --wait-submit 30`. Report each task's terminal handle, and remind the user that an agent whose state `orca worktree ps` shows as `waiting` is waiting on them. This command does not read or answer that prompt itself. Append a record per task to `.parallel/sessions.json`:

   ```json
   {"task": "<task-name>", "mode": "orca", "identifier": "<terminal handle>", "started": "<current timestamp>"}
   ```

7. With **`mode: herdr`**, say that Orca replaced Herdr and that `mode: orca` in `.claude/parallel.yml` is the way to dispatch to terminals, then fall back to step 4's behavior.

## Rules

- Never merge, never tick a review finding, never advance a task's state. Every gate `/b-implement` and `/b-review` already have stays exactly as it is. This command only decides how many tasks may be waiting on the user at once.
- Never write inside `.claude/` other than reading `parallel.yml`.
- `.parallel/sessions.json` is written once per dispatch and never rewritten to reflect live status. Live status comes from the dispatch mechanism itself (`orca worktree ps`, or the harness's own background-task notifications).

## Output shape

```text
Safe to dispatch: 2026-08-04-export-excel, 2026-08-04-fix-login

Dispatched via orca:
  2026-08-04-export-excel → terminal term_5c1e0a
  2026-08-04-fix-login    → terminal term_8a21f4

An agent showing "waiting" is waiting on you. This command will not
answer it. Check with `orca worktree ps`.
```
