---
name: baozi-parallel
description: Dispatch two or more independent planned tasks at once, without weakening any existing approval gate
argument-hint: "<task1> <task2> [...]"
---

# `/baozi-parallel <task1> <task2> [...]`

This command starts building and stops there. To take each task through tests, review, and an MR, ask `baozi-conductor`.

## Steps

1. For each given task, run `sh .claude/scripts/task-list.sh .` and confirm it reports state `planned`. Stop at a task that does not, name its state, and point at `/baozi-plan` or `/baozi-implement`, whichever fits.
2. Run `sh .claude/scripts/scope-overlap.sh . <task1> <task2> [...]`. If it exits non-zero, show its output verbatim and stop. The user decides which task goes first.
3. Run `sh .claude/scripts/switches.sh .` and read its `parallel.mode` and `parallel.kind` rows. A value of `-` reads as the default, `manual` for the mode and `claude` for the kind.
4. With **`manual`**, print the confirmed-safe task list and stop. The user runs `/baozi-implement` for each task, in working copies they isolate as they choose.
5. With **`subagent`**, dispatch one background `baozi-coder` agent per task. The agents share this working tree. Step 2 ruled out a shared path, and `scope-check.sh` counts a path in another building task's scope as that task's change.
   - Give each agent one instruction: run `/baozi-implement <task-name>` in this repository, then end with a report under 300 words. The report gives the files changed, the test command and its result, and what it is blocked on and who must supply it. A blocked agent says what it needs and stops without waiting or retrying.
   - Relay each report to the user as it arrives, without waiting for the other agents.
   - For each dispatched task, append a record to `.parallel/sessions.json`, creating `.parallel/` when it is missing:

   ```json
   {"task": "<task-name>", "mode": "subagent", "identifier": "<agent id or name>", "started": "<current timestamp>"}
   ```

6. With **`orca`**, first print this session's handle with `printf '%s\n' "${ORCA_TERMINAL_HANDLE:-none}"`. On `none`, say this session is not inside an Orca terminal, run no `orca` command, and fall back to step 4.

   If the check passes: for each task, open a terminal running `parallel.kind` (`orca terminal create --worktree "path:$PWD" --title <task-name> --command <kind> --json`, which returns `handle`). Wait for it with `orca terminal wait --terminal <handle> --for tui-idle --timeout-ms 60000`, and prompt it with `orca terminal send --terminal <handle> --text "/baozi-implement <task-name>" --enter --wait-submit 30`. Report each task's terminal handle, and remind the user that an agent whose state `orca worktree ps` shows as `waiting` is waiting on them. This command does not read or answer that prompt itself. Append a record per task to `.parallel/sessions.json`:

   ```json
   {"task": "<task-name>", "mode": "orca", "identifier": "<terminal handle>", "started": "<current timestamp>"}
   ```

7. With **`herdr`**, say that Orca replaced Herdr and that `parallel-mode: orca` in `.claude/switches.yml` is the way to dispatch to terminals, then fall back to step 4.

## Rules

- Never merge, never tick a review finding, never advance a task's state. Every gate `/baozi-implement` and `/baozi-review` already have stays exactly as it is. This command only decides how many tasks may be waiting on the user at once.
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
