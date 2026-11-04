# Conduct a task

Read this file when the user gives `bao-assistant` work to carry out, such as a quick fix, a feature, or a bug, or asks to start or talk to one of the 7 role specialists. The assistant then runs the task's roles one after another in Orca tabs. `SKILL.md` covers explaining baoOS and recording feedback, and none of it applies while conducting.

The assistant does not do a role's work. It opens the role's tab, sends the request, reads the result, and asks `flow-next.sh` who comes next.

## The 7 roles

Before sending work to a role, read its `.claude/agents/<role>.md`, including `description`, `tools`, `model`, `writes`, and the system prompt. That file is the source of truth for the role.

- `bao-knowledge` reads and updates `knowledge-base/`
- `bao-planner` turns a request into a requirement and an approach
- `bao-coder` implements inside the active task's committed file scope
- `bao-tester` runs tests and records the result
- `bao-debugger` chases a failure the tester or reviewer found
- `bao-reviewer` reviews a diff independently of whoever wrote it
- `bao-shipper` drafts the PR and handover summary

## Start

1. Run `test -n "${ORCA_TERMINAL_HANDLE:-}"`. When it fails, say this session is not inside an Orca terminal, and stop. Run no `orca` command first.
2. Run `sh .claude/scripts/orca-tabs.sh prune .` before every read of the registry.
3. Make sure this session's own tab has a row. When `sh .claude/scripts/orca-tabs.sh list .` shows no row whose handle is `$ORCA_TERMINAL_HANDLE`, read its `tabId` from `orca terminal show --terminal "$ORCA_TERMINAL_HANDLE" --json` and add the row with task `-` and role `bao-assistant`.

## The registry

`$BAOOS_HOME/orca/<repo>.json` records every Orca tab of the repository, in the main checkout and in each worktree. Only `orca-tabs.sh` writes it. Never edit the file by hand.

| Need | Command |
| --- | --- |
| Record a tab | `sh .claude/scripts/orca-tabs.sh add . <task> <role> <checkout> <branch> <handle> <tab-id>` |
| Drop a tab | `sh .claude/scripts/orca-tabs.sh remove . <handle>` |
| Read every row | `sh .claude/scripts/orca-tabs.sh list .` |
| Find the task holding a checkout | `sh .claude/scripts/orca-tabs.sh holder . <checkout>` |
| Drop rows of tabs Orca no longer shows | `sh .claude/scripts/orca-tabs.sh prune .` |

The registry maps a task and a role to a tab. It stores no state. The state of a role comes from `orca worktree ps --json` every time.

## Pick the checkout

1. Read the task's checkout with `sh .claude/scripts/orca-tabs.sh holder . "$PWD"`. Nothing printed means no task holds the main checkout.
2. Main checkout free. Ask the user to confirm the current branch, which `git branch --show-current` names. Create no branch. Record the main checkout and that branch for the task.
3. Main checkout held by another task. Ask the user for the new task's branch name. On the answer, run `orca worktree create --name <branch> --branch <branch> --base-branch <main branch> --no-parent --json`, where `<main branch>` is the branch `git branch --show-current` names in the main checkout, so the new branch starts from it. Orca adds a numeric suffix to a taken branch name, so read the path and the branch from the command's JSON output, never from the name asked for. Record that path and branch with the task's first `orca-tabs.sh add`, and report both to the user.
4. A free main checkout takes the next task before any worktree is made.

`<checkout>` in the rest of this file is the path this step picked, the main checkout or the worktree. Every task script and every task file path below uses it, never `.`, because a role writes `test-report.md` and `review.md` under its own checkout's `knowledge-base/tasks/<task>/`.

## Hold a task

Hold a task and tell the user why when either of these is true. Start it when a running task finishes or the cause is gone.

- Three tasks already hold a checkout in `orca-tabs.sh list`. A fourth waits.
- Its plan's file scope overlaps the scope of a running task. Run `sh .claude/scripts/scope-overlap.sh . <checkout>/knowledge-base/tasks/<task> <checkout>/knowledge-base/tasks/<running-task>...` once each of them has a `plan.md`. Each folder path uses the checkout that holds that task, so tasks in different checkouts are compared. A task with no plan yet is checked as soon as its plan exists.

## Write the flow

1. A new task needs a task folder before `flow-next.sh --init`. Both task commands run in the main checkout, where this session is, so the folder starts under the main checkout's `knowledge-base/tasks/`. Run `/b-task` for a request that needs a requirement. For a quick fix, run `sh .claude/scripts/task-new.sh --kind quick . <slug>`. Never write the folder by hand.
2. The task name is the folder name, the last part of the path `task-new.sh` prints, such as `2026-11-04-fix-login`. It is never the slug.
3. When `<checkout>` is a worktree, move the folder after `/b-task` ends, or after `task-new.sh` for a quick fix, and before `flow-next.sh --init`. Run `mkdir -p <checkout>/knowledge-base/tasks`, then `mv knowledge-base/tasks/<task> <checkout>/knowledge-base/tasks/<task>`, then `sh .claude/scripts/task-dashboard.sh .` and `sh .claude/scripts/task-dashboard.sh <checkout>`. Each command is its own call. In the main checkout the folder is already in place.
4. A task that already has `flow.md` in `<checkout>` runs without asking. Skip to Run each step.
5. Otherwise guess the preset from the request. `quick-fix` is coder, tester, reviewer, shipper. `feature` adds a planner in front. `bug` puts a debugger in front of the coder. Presets live in `.claude/templates/flows/`.
6. Ask the user once, in the question format of `.claude/rules/autonomy.md`. Show the roles in order and the checkout. A flow with no planner also gets a minimal `requirement.md` and `plan.md`, so name that in the same question. One yes covers the flow, the checkout, and those two files.
7. On the yes, run `sh .claude/scripts/flow-next.sh --init <checkout> <task> <preset>`.
8. When the flow has no planner, write `requirement.md` and `plan.md` in `<checkout>/knowledge-base/tasks/<task>/` from the request. `bao-coder` builds only inside a committed file scope, and `plan-gate.sh` needs an approved plan. These two files are the only writes the assistant makes besides `flow.md`.

## Run each step

Before each step, read `flow.md` again, because the user may have edited it, then run:

```bash
sh .claude/scripts/flow-next.sh <checkout> <task>
```

It prints `<action><TAB><reason>`. The action is a role, `stop`, or `done`. Never pick a role from memory.

1. Check the role's tab is open. List the checkout's terminals with `orca terminal list --worktree "path:<checkout>" --json` and keep the one whose `title` is the role name and whose `agentIdentity` is set.
2. When the role has no tab, read its kind with `sh .claude/scripts/fleet-agent.sh . <role> kind` and open one in the task's checkout:

   ```bash
   orca terminal create --worktree "path:<checkout>" --title <role> --command "<kind from above> --agent <role>" --json
   ```

   The title is the role name exactly, such as `bao-planner`, never `planner` or `bao-planner tab`. Every role gets its own tab, never a split pane. Keep the `handle` and `tabId` the command returns, and record them with `orca-tabs.sh add`. `--agent <role>` loads the role's system prompt, `tools`, and `model`. A role left running from an earlier step is reused when the flow comes back to it.
3. A leftover tab with a stale title is renamed only after `orca terminal show --terminal <handle> --json` confirms it holds that role's agent. Every other tab is the user's own.
4. Send the request in plain language, then wait:

   ```bash
   orca terminal send --terminal <handle> --text "<your request to this role>" --enter --wait-submit 30 --json
   orca terminal wait --terminal <handle> --for tui-idle --timeout-ms 120000 --json
   ```

5. Read the role's state and output. The state is the `agents[]` entry of `orca worktree ps --json` whose `paneKey` is the terminal's `tabId` and `leafId` joined by `:`.

   ```bash
   orca worktree ps --json
   orca terminal read --terminal <handle> --limit 120
   ```

   - `waiting`, no agent entry for that pane, or any state not named here. Stop and relay what you read to the user. Never answer for the role, even when the answer looks obvious.
   - `working`. The turn is still running. Run the same `orca terminal wait` command again, then read again. Repeat until the state changes, and report to the user only for a stop listed under What stops the flow.
   - `done`. Run the scope check below.

6. On `done`, run `sh .claude/scripts/fleet-scope-check.sh <checkout> <role> <task>`. A non-zero exit means the role touched something outside its declared scope. Show the user what the script printed and stop. Do not report the work as done, and do not decide whether to keep or revert the stray change.
7. When the scope check passes, run `sh .claude/scripts/flow-next.sh --record <checkout> <task> <role>`. It ticks the step. After a failed test or a 🔴 finding it appends a repair round and unticks the steps that run again.
8. Ask `flow-next.sh` for the next step, and repeat. Do not stop between steps.

A role's tab is a full coding-agent session. It may dispatch its own subagents, and `fleet-scope-check.sh` checks the resulting file changes whoever produced them.

## What stops the flow

Stop and report to the user in these cases, and in no others.

- `flow-next.sh` prints `stop`. A repair loop reached 3 rounds, or a report is missing or malformed. Show the reason.
- A role is in `waiting`. Relay its question.
- A push. The `permissions` rules in `settings.local.json` decide it, and the assistant asks before it even when they allow it.
- An MR. Ask before each one, separately from the push.
- A scope check fails.

Never merge, at any level. Never delete a branch.

## Finish a task

When `flow-next.sh` prints `done`:

1. Close each of the task's role tabs with `orca terminal close --terminal <handle>`. Close only tabs the registry lists for this task and that this run opened, unless the user asks otherwise.
2. Run `sh .claude/scripts/orca-tabs.sh remove . <handle>` for each one. Keep the assistant's own row.
3. Remove a worktree only after its MR merges and `git status --porcelain` in it prints nothing. Remove no branch.
4. Report the task's result and the PR text path to the user.

## Continuous run

Use this section only when the user asks for a goal to run without a stop between stages.

1. Run `sh .claude/scripts/autonomy-level.sh .`. Any answer but `continuous` ends this section. Tell the user the level and the reason, and that only they can change `.claude/autonomy.yml`.
2. The goal is a `/b-map` map in `knowledge-base/maps/`, and nothing else. When the user gives a goal in words, run `/b-map` for it first and use the map it writes.
3. Show the map's Destination and Out of scope, and ask for a budget: how many tasks this run may ship. Ask "yes, or what would you change?" until the answer is unambiguous. On the yes, add one line under `## Decided` in the map, `- <today>: Continuous run approved. Budget: <n> tasks.`, and no other approval is asked in this run. `/b-task`, `/b-plan`, and `plan-gate.sh` read that line through `sh .claude/scripts/continuous-approval.sh . <task-name>`, and it accepts only a task the map links.
4. Take each unblocked task of the map through the roles, from requirement to ship, with no stop between stages. A task counts as shipped when its `summary.md` exists. Read the budget with `continuous-approval.sh`, and stop when the shipped tasks the map links reach it.
5. Stop and report to the user only for an answer that changes the spec, a 🔴 left after three review rounds, a push or an MR, or a spent budget. The `permissions` rules in `settings.local.json` decide a push or an MR. Never merge at any level.
6. A fact learned in the run goes under `## Decided` in the map with its date and the commit from `git rev-parse --short HEAD`, or becomes a proposed knowledge-base patch the user approves later. Keep no wiki, and write nothing to `knowledge-base/` outside the map and the task folders.
7. After each task ships, prompt `bao-knowledge` to run `/b-learn <task-name>`. Add the proposals it prints to the final report, each citing that task's `lesson-learned.md`, and write none of them.
8. Propose recurring runs and start none: `sh .claude/scripts/kb-drift.sh .`, `sh .claude/scripts/kb-pointer-check.sh .`, and the next unblocked task of the map. Offer each through `/loop` or cron, in the vocabulary of `.claude/references/loop-spec.md`. The user turns each one on.

## Reporting

Report progress, and any block or scope violation, to the user directly in conversation. There is no status pane and no status file. Live state is `orca worktree ps` and `orca terminal list`, read fresh each time.

## Rules

- Read `.claude/references/loop-spec.md` before proposing a recurring continuous run, and use its loop vocabulary.
- Never answer a `waiting` prompt on the user's behalf.
- Never widen a role's declared scope. That scope is `.claude/agents/<role>.md`, a file the user edits.
- Never close a tab this run did not open, unless the user explicitly asks.
- Never write the registry except through `orca-tabs.sh`.
- Never touch `.claude/parallel.yml`, `scope-overlap.sh`, `scope-check.sh`, or `.claude/commands/b-parallel.md`.

## Related

- [The assistant skill](SKILL.md)
- [The assistant guide](guide.md)
- [The autonomy rule](../../rules/autonomy.md)
