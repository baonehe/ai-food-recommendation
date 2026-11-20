# Conduct a task

Read this file when the user gives `baozi-conductor` work to carry out, such as a quick fix, a feature, or a bug, or asks to start or talk to one of the 7 role specialists. The assistant then runs the task's roles one after another in Orca tabs. `SKILL.md` covers explaining Baozi and recording feedback. Only its Rules section applies while conducting.

The assistant does not do a role's work. It opens the role's tab, sends the request, reads the result, and asks `flow-next.sh` who comes next.

## The 7 roles

Before sending work to a role, read its `.claude/agents/<role>.md`, including `description`, `tools`, `model`, `writes`, and the system prompt. That file is the source of truth for the role.

- `baozi-librarian` reads and updates `knowledge-base/`
- `baozi-planner` turns a request into a requirement and an approach
- `baozi-coder` implements inside the active task's committed file scope
- `baozi-tester` runs tests and records the result
- `baozi-debugger` chases a failure the tester or reviewer found
- `baozi-reviewer` reviews a diff independently of whoever wrote it
- `baozi-shipper` drafts the PR and handover summary

## Start

The user starts this session in an Orca tab with `claude --agent baozi-conductor --permission-mode auto`. In manual mode, every command that expands a shell variable stops on a permission prompt, starting with step 1 below. When that happens, tell the user to restart the session with that command.

1. Print this session's handle with `printf '%s\n' "${ORCA_TERMINAL_HANDLE:-none}"`. On `none`, say this session is not inside an Orca terminal, and stop. Run no `orca` command first.
2. Run `sh .claude/scripts/orca-tabs.sh prune .` before every read of the registry.
3. Make sure this session's own tab has a row. When `sh .claude/scripts/orca-tabs.sh list .` shows no row whose handle is the one step 1 printed, read its `tabId` from `orca terminal show --terminal "$ORCA_TERMINAL_HANDLE" --json` and add the row with task `-` and role `baozi-conductor`. Then record the same id in this checkout's tab file with `sh .claude/scripts/orca-tabs.sh set-tab . . baozi-conductor <tab-id>`. Skip this step when another session dispatched you through the Agent tool, as `/baozi-help` does: `ORCA_TERMINAL_HANDLE` then names that session's tab, the tab belongs to that session, and recording it would send the next request into it.

## The registry

`$BAOZI_HOME/orca/<repo>.json` records every Orca tab of the repository, in the main checkout and in each worktree. Only `orca-tabs.sh` writes it. Never edit the file by hand.

| Need | Command |
| --- | --- |
| Record a tab | `sh .claude/scripts/orca-tabs.sh add . <task> <role> <checkout> <branch> <handle> <tab-id>` |
| Drop a tab | `sh .claude/scripts/orca-tabs.sh remove . <handle>` |
| Read every row | `sh .claude/scripts/orca-tabs.sh list .` |
| Find the task holding a checkout | `sh .claude/scripts/orca-tabs.sh holder . <checkout>` |
| Drop rows of tabs Orca no longer shows | `sh .claude/scripts/orca-tabs.sh prune .` |

The registry maps a task and a role to a tab. It stores no state. The state of a role comes from `orca worktree ps --json` every time.

Each checkout also has its own tab file, `.claude/agents/orca-tabs.yml`, with one slot per agent that gets a tab: `baozi-conductor` and the seven flow roles. An empty slot means the agent has no tab yet. A slot with a tab id means the agent's tab is open, and every step of that agent in that checkout goes to it. The developer reads and edits the file. Only `orca-tabs.sh` writes it, and it is the one file this skill writes inside `.claude/`. It is the project's own file, so an upgrade keeps it. Tell the developer to keep it out of git, because a tab id belongs to one machine.

| Need | Command |
| --- | --- |
| Read every slot of a checkout | `sh .claude/scripts/orca-tabs.sh slots . <checkout>` |
| Read one agent's tab | `sh .claude/scripts/orca-tabs.sh tab . <checkout> <role>` |
| Record a new tab in its slot | `sh .claude/scripts/orca-tabs.sh set-tab . <checkout> <role> <tab-id>` |

`prune` also empties every slot whose tab has no connected terminal in `orca terminal list`, even when `orca worktree ps` still lists an agent for it, as it does for a tab that died in an Orca restart.

## Pick the checkout

The checkout and the branch are reversible execution in `.claude/rules/autonomy.md`. Decide each one alone and ask nothing. Step 7 logs the choice and reports it.

1. Read the task's checkout with `sh .claude/scripts/orca-tabs.sh holder . "$PWD"`. Nothing printed means no task holds the main checkout.
2. Read the default branch with `git rev-parse --abbrev-ref origin/HEAD`, and drop its `origin/` prefix. When the command fails, take `main`, or else `master`, whichever `git rev-parse --verify --quiet` finds. Ask the user for the default branch only when neither exists.
3. Main checkout free and on a branch other than the default. Use the current branch, which `git branch --show-current` names, without asking. Create no branch. Record the main checkout and that branch for the task. Commits made on that branch before the task's first checkpoint stay as they are.
4. Main checkout free and on the default branch. Name the branch `baozi/<slug>`, where `<slug>` is a short kebab-case phrase from the request, the same one that goes to `task-new.sh`. When `git rev-parse --verify --quiet refs/heads/<branch>` finds that name, append `-2`, then `-3`. Run `git switch -c <branch>` in the main checkout. Uncommitted changes stay in the working tree. Record the main checkout and that branch for the task. Never commit a task on the default branch.
5. Main checkout held by another task. Name the new task's branch as step 4 does, then run `orca worktree create --name <branch> --branch <branch> --no-parent --json`. The command names no base, so the new branch starts from the repository's default base, never from the branch of another running task. Orca adds a numeric suffix to a taken branch name, so read the path and the branch from the command's JSON output, never from the name asked for. Record that path and branch with the task's first `orca-tabs.sh add`.
6. A free main checkout takes the next task before any worktree is made.
7. Keep the choice for Write the flow, which logs it in `flow.md` and reports it.

`<checkout>` in the rest of this file is the path this step picked, the main checkout or the worktree. Every task script and every task file path below uses it, never `.`, because a role writes `test-report.md` and `review.md` under its own checkout's `knowledge-base/tasks/<task>/`.

## Hold a task

Hold a task and tell the user why when either of these is true. Start it when a running task finishes or the cause is gone.

- Three tasks already hold a checkout in `orca-tabs.sh list`. A fourth waits.
- Its role's tab is still working on another task, which Record the tab in `.claude/references/role-tab.md` finds. The task keeps no step in flight, and the next pass runs Send a step for it again.
- Its plan's file scope overlaps the scope of a running task. Run `sh .claude/scripts/scope-overlap.sh . <checkout>/knowledge-base/tasks/<task> <checkout>/knowledge-base/tasks/<running-task>...` once each of them has a `plan.md`. Each folder path uses the checkout that holds that task, so tasks in different checkouts are compared. A task with no plan yet is checked as soon as its plan exists.

## Write the flow

1. A new task needs a task folder before `flow-next.sh --init`. Both task commands run in the main checkout, where this session is, so the folder starts under the main checkout's `knowledge-base/tasks/`. Run `/baozi-task` for a request that needs a requirement. The assistant runs `/baozi-task` itself through the Skill tool and never asks the user to type it. For a quick fix, run `sh .claude/scripts/task-new.sh --kind quick . <slug>`. Never write the folder by hand.
   Before `/baozi-task`, run `sh .claude/scripts/kb-status.sh . --gate --needs SCOPE.md`, the gate `/baozi-task` runs first. On a block, give `baozi-librarian` the work in its tab, as `.claude/references/role-tab.md` says, with the slug as the task label: run `/baozi-knowledge` for each page the gate names. Tell the user that line, wait for the librarian with `orca-tabs.sh ready`, relay any question it asks, then run the gate again. Run `/baozi-task` once the gate passes. When it still blocks on a page the librarian worked on, hold the request and tell the user which page.
2. The task name is the folder name, the last part of the path `task-new.sh` prints, such as `2026-11-04-fix-login`. It is never the slug.
3. When `<checkout>` is a worktree, move the folder after `/baozi-task` ends, or after `task-new.sh` for a quick fix, and before `flow-next.sh --init`. Run `mkdir -p <checkout>/knowledge-base/tasks`, then `mv knowledge-base/tasks/<task> <checkout>/knowledge-base/tasks/<task>`, then `sh .claude/scripts/task-dashboard.sh .` and `sh .claude/scripts/task-dashboard.sh <checkout>`. Each command is its own call. In the main checkout the folder is already in place.
4. A task that already has `flow.md` in `<checkout>` runs without asking. Skip to Run each step.
5. Otherwise use the preset `sh .claude/scripts/flow-config.sh . preset` prints, the project's default from `.claude/flow.yml`. When it prints nothing, pick the preset from the request. `quick-fix` is coder, tester, reviewer, shipper. `feature` adds a planner in front. `bug` puts a debugger in front of the coder. Presets live in `.claude/templates/flows/`.
6. Ask nothing about the flow, the checkout, or the dispatch. Each is reversible execution in `.claude/rules/autonomy.md`, so decide it alone. The user changes it by editing `flow.md` or by telling the conductor.
7. Run `sh .claude/scripts/flow-next.sh --init <checkout> <task> <preset>`. It writes the `Dispatch:` line into `flow.md`. When the user already approved `requirement.md`, it also logs a `stop` line for that approval, so `flow-time.sh` counts the stop `/baozi-task` made before `flow.md` existed.
   Then read it with `sh .claude/scripts/flow-config.sh <checkout> dispatch <task>`. The assistant conducts only a task whose dispatch is `tabs`, because it has no Agent tool. On `subagent`, run nothing for the task, and tell the user to set `Dispatch: tabs` in its `flow.md` or run its commands in a session of its own, where each role runs as a subagent.
   Then log the choices with `sh .claude/scripts/flow-next.sh --log <checkout> <task> decide "checkout <path>, branch <branch>, preset <preset>, dispatch <dispatch>"`, and tell the user the same line. The conductor writes no `progress.md`, so this `decide` line is the record the autonomy rule asks for.
8. When the flow has no planner, write a minimal `requirement.md` and `plan.md` in `<checkout>/knowledge-base/tasks/<task>/` from the request. `baozi-coder` builds only inside a committed file scope, and `plan-gate.sh` needs an approved plan. These two files are the only writes the assistant makes besides `flow.md` and the lines `scope-extend.sh` writes. Then ask once, in the question format of `.claude/rules/autonomy.md`, showing both files. One yes approves them, and no step starts before it. A flow with a planner reaches the same stop in the planner's tab, which asks for the requirement and the plan.

## Run each step

Run every running task in one loop. Send a step's request and never wait on that tab, so a task the user gives while another runs starts at once. Claude Code delivers a message the user types between tool calls, so no single call may block for long.

A task has a step in flight from the moment its request is sent until its result is handled. Keep the handle of each tab with a step in flight.

Each pass of the loop:

1. Start or advance every task that has no step in flight and can move. A task the user just gave counts, once it has a checkout, passes Hold a task, and has its flow. Run Send a step for each of them.
2. Run `sh .claude/scripts/orca-tabs.sh ready . 120 <handle>...` with the handle of every tab that has a step in flight. It polls `orca worktree ps --json` every 5 seconds and prints the first of those rows whose agent is not working, as the registry row, a tab, and the state.
   - Exit 3. Every tab is still working at the timeout. Start the next pass.
   - Exit 1. No handle names a task row, or Orca failed, and the message on stderr says which. With no step in flight the loop is over. Otherwise report the stderr message to the user.
   - Exit 0. Run Handle a result for the printed row, then start the next pass.
3. Stop the loop when no task has a step in flight and none can move. A task held for a question or a stop does not count as one that can move.

### Send a step

Before each step, read `flow.md` again, because the user may have edited it, then run:

```bash
sh .claude/scripts/flow-next.sh <checkout> <task>
```

It prints `<action><TAB><reason>`. The action is a role, `stop`, or `done`. Never pick a role from memory.

When the action is `baozi-planner`, first run `sh .claude/scripts/kb-status.sh <checkout> --gate --needs ARCHITECTURE.md --needs CONVENTIONS.md`, the gate `/baozi-plan` runs. On a block, run `sh .claude/scripts/flow-next.sh --add <checkout> <task> baozi-librarian "<pages> not filled, which /baozi-plan needs"`, tell the user that line, and send this step again: the librarian now comes first, and its request is to run `/baozi-knowledge` for each page the gate named. When the gate still blocks on a page after a librarian step for it, hold the task and tell the user which page.

The request to `baozi-planner` for a first plan is to run `/baozi-plan <task>` and ask the user for the plan approval. Read `<checkout>/knowledge-base/tasks/<task>/plan.md` before wording it. When the Draft `plan.md` has text under **Agreed scope**, the request says the user already agreed that scope, so the planner must start from it and ask only when the plan needs a change to it, as step 5 of `.claude/skills/baozi-plan/SKILL.md` says. With no agreed scope, the request names no scope question, and `/baozi-plan` asks its own.

1. Find the role's tab as Find the tab in `.claude/references/role-tab.md` says. Its step 2 already passed in Start. Its step 1 runs before each step, because the user may edit the `Dispatch:` line.
2. When the role's slot is empty, open a tab as Open a tab in that file says, without asking.
3. Record the tab as Record the tab in that file says. Use its handle for the steps below.
4. Right before sending the request, take the scope snapshot:

   ```bash
   sh .claude/scripts/fleet-scope-check.sh snapshot <checkout> <task>
   ```

   It records the path and a content checksum of every path `git status` lists in `<checkout>`, under that checkout's own git directory. The check never judges the task's own `flow.md`, because step 7 logs the send there after the snapshot. The checkpoint after each step commits that step's files, so the status holds mostly the user's own uncommitted work when a step starts. The check after `done` judges only the paths that changed since this snapshot. Take it again before every step, including a role the flow comes back to. An answer relayed to a role whose step is still open starts no step, so it takes no snapshot. A new one would hide every file the role wrote before its question from the check.
5. When `flow-next.sh` printed a repair, record the repair round now, before sending the request. It printed a repair when the role is not the next unticked step in `flow.md`: `baozi-debugger` after a failed test, or the `repair-role` of `.claude/flow.yml` after an open 🔴, or after an open 🟡 when `loop-on` is `yellow`. Run `sh .claude/scripts/flow-next.sh --record <checkout> <task> <role>`. It appends the round and unticks the steps that run again. The repair role fixes the failure, so once it is done the failure no longer shows, and `flow-next.sh` could not record the round any more.
   A review repair sent to `baozi-planner` asks it to run `/baozi-plan` for the next plan version from the open findings in `review.md`. When `sh .claude/scripts/flow-config.sh <checkout> planner-decides` prints `yes`, the request also says to answer each finding itself and approve the new version with `sh .claude/scripts/task-approve.sh --by flow plan . <task>`, without asking the user. The first plan always waits for the user's yes.
   When the repair role reports that an open 🟡 or 🟢 needs no code change because a `knowledge-base/` page is missing or out of date, run `sh .claude/scripts/flow-next.sh --add <checkout> <task> baozi-librarian "<page> for <file:line>"` and tell the user that line. The librarian runs `/baozi-knowledge` for that page before the tester and reviewer run again. To keep a finding as it is, the user says so, and you run `sh .claude/scripts/review-tick.sh <checkout> <task> <file:line> accepted "<the user's reason>"`. `flow-next.sh` then stops looping on it. Never accept a finding without the user's word. A 🔴 cannot be accepted.
6. Send the request in plain language, and do not wait on the tab:

   ```bash
   orca terminal send --terminal <handle> --text "<your request to this role>" --enter --wait-submit 30 --json
   ```

   The task has a step in flight now. Add the tab's handle to the handles that step 2 of the loop passes to `ready`.
7. Log the send with `sh .claude/scripts/flow-next.sh --log <checkout> <task> send "<role>, <reason flow-next.sh printed>"`.

When `flow-next.sh` prints `stop`, log it with `--log <checkout> <task> stop "<reason>"` before you tell the user. Log every hold twice: the `result` line, then `--log <checkout> <task> stop "<role> <state>: <reason>"`, so `flow-time.sh` counts it. When it prints `done`, log `--log <checkout> <task> done "every step ticked"`.

`--record` and `--approve` log their own line. The log is the `## Log` section of `flow.md`, one line per event with its UTC time, and only `flow-next.sh` writes it. Never edit or delete a log line.

### Change the flow

The steps in `flow.md` are reversible execution in `.claude/rules/autonomy.md`. Change them alone whenever the task needs it, and tell the user the line in the same reply. Each command logs a `decide` line with the reason.

| Need | Command |
| --- | --- |
| Run a role before the next open step | `sh .claude/scripts/flow-next.sh --add <checkout> <task> <role> "<reason>"` |
| Drop an open step the task no longer needs | `sh .claude/scripts/flow-next.sh --drop <checkout> <task> <role> "<reason>"` |

- A `knowledge-base/` page a step needs is not filled. Add `baozi-librarian`, as Send a step says.
- A test fails and the coder's report names no cause. Add `baozi-debugger`.
- The work grew past what the plan covers, or a quick fix turned out to need a design choice. Add `baozi-planner`.
- The user already named the cause the `bug` preset's debugger would look for. Drop `baozi-debugger`.

`--drop` refuses `baozi-tester`, `baozi-reviewer`, and `baozi-shipper`, because each writes a report a ship gate reads.

### Handle a result

`ready` prints the registry row and the state of one tab. The state is the `agents[]` entry of `orca worktree ps --json` whose `paneKey` is the row's tab id and the terminal's leaf id joined by `:`, and `ready` prints `missing` when there is no such entry. Read the role's output:

```bash
orca terminal read --terminal <handle> --limit 120
```

- `missing`. The role's tab is gone, such as a closed tab or a crashed session. Log `--log <checkout> <task> result "<role> missing, reopening its tab"`. Run `sh .claude/scripts/orca-tabs.sh remove . <handle>`, then Open a new tab as Open a tab in `.claude/references/role-tab.md` says, record it, and run Send a step again for the same step. Reopen a tab once per step: when the log already holds that line for this role since its last `send`, hold the task as the next bullet says.
- `waiting`, or any state not named here. Log `--log <checkout> <task> result "<role> <state>, waiting for the user"`, then log `--log <checkout> <task> stop "<role> <state>: <reason>"`. Hold this task and take the handle out of the handles in flight. Never answer for the role, even when the answer looks obvious.
- `done`, and the output ends with a question in the format of `.claude/rules/autonomy.md`, a line that starts with `❓ **Q<n>**` followed only by its body and its ➡️ line. Orca shows `done` for a role that ended its turn on a question, so the step is still open. Log `--log <checkout> <task> result "<role> done, its turn ended on a question for the user"`, then log `--log <checkout> <task> stop "<role> done: <what the question waits on>"`. Hold this task as the `waiting` bullet says, and relay the question to the user. Run neither the scope check nor `--record`, and commit no checkpoint.
- `done` with no open question. Run the scope check below.

Before asking the user, run `sh .claude/scripts/orca-tabs.sh ready . 0 <handle>...` with the handles still in flight, and handle each row it prints, until it exits 3. Then put every question collected in one message, in the format of `.claude/rules/autonomy.md`. Each question's title names its task, and the numbers keep counting across rounds. A question holds only its own task, and every other task keeps running. On the user's answer, send it unchanged to that role's tab with `orca terminal send`, and put the handle back in flight. Take no scope snapshot for the answer and run no other step of Send a step, because the snapshot taken when the step was sent still covers it.

1. On a `done` with no open question, run `sh .claude/scripts/fleet-scope-check.sh <checkout> <role> <task>`, then log `--log <checkout> <task> result "<role> done, scope check exit <n>"`. A non-zero exit means the role changed something outside its declared scope since the snapshot.
   When `sh .claude/scripts/fleet-agent.sh <checkout> <role> writes` prints `plan-scope`, the role builds the task, so keep its change: run `sh .claude/scripts/scope-extend.sh <checkout> <task> "<why the role needed it, from its output>" <path>...` with each path the check printed after `!`. On exit 0, log `--log <checkout> <task> decide "scope: <paths> added after <role>'s step"`, tell the user that line, and run the scope check again.
   Hold the task when the role's writes are not `plan-scope`, when `scope-extend.sh` exits 1 because another task is being built, or when the check fails again. Log the hold as `result "<role> done, scope check exit <n>, holding for the user"`, then log `--log <checkout> <task> stop "<role> scope check exit <n>: <first line the script printed>"`. Show the user what the script printed. Do not report the work as done, and do not decide whether to keep or revert the stray change. A `no scope snapshot` warning means step 4 of Send a step was skipped, so every changed path was checked. Tell the user.
   For each path the check printed as `Written outside this task`, pass or fail, tell the user once that another session in the checkout wrote it and the task leaves it alone. Ask nothing about it, and do not stop the flow for it.
2. When the scope check passes, run `sh .claude/scripts/flow-next.sh --record <checkout> <task> <role>`. It ticks the step. A repair step was recorded when it was sent. Do not record it again.
3. Commit a checkpoint of the step with `sh .claude/scripts/checkpoint.sh commit <checkout> <task> <role>`. For a repair step, add its round as a fourth argument, such as `"review round 2"`. It commits only the plan's declared files and the task folder, as `checkpoint(<task>): <role>`, so a stray path and the user's own uncommitted work stay out. For `baozi-librarian` it also commits the `knowledge-base/` pages that changed since the step's snapshot, outside every other task's folder. It prints `nothing to checkpoint` and exits 0 when those paths did not change. On a non-zero exit, show its message, run `--log <checkout> <task> checkpoint "<role> skipped: <first line of its message>"`, and go on, because a checkpoint is a restore point and never a gate. Never bypass a commit hook, never amend a commit, and never push a checkpoint. On success, log `--log <checkout> <task> checkpoint "<role> <short sha>"`.
4. When the role is one of the roles `sh .claude/scripts/flow-config.sh <checkout> clear-after` prints, send `/clear` to its tab with `orca terminal send --terminal <handle> --text "/clear" --enter --json`, so its next step starts from the task files alone.
5. Take the handle out of the handles in flight. The task has no step in flight, so step 1 of the next pass asks `flow-next.sh` for its next step. Do not stop between steps.

A role's tab is a full coding-agent session. It may dispatch its own subagents, and `fleet-scope-check.sh` checks the resulting file changes whoever produced them.

## What stops the flow

Stop the task and report to the user in these cases, and in no others. The other tasks keep running. Every other choice is reversible execution in `.claude/rules/autonomy.md`, so implement, test, and review run one after another with no yes from the user, and the conductor logs what it decided.

- The requirement and the plan. `/baozi-task` and the planner wait for the user's yes, and so does the minimal pair a flow with no planner gets.
- `flow-next.sh` prints `stop`. A repair loop reached 3 rounds, a report is missing or malformed, or `review.md` has an open 🔴 `security` finding. Show the reason. For a security finding, show each one and ask whether the coder may fix it. On the yes, run `sh .claude/scripts/flow-next.sh --approve <checkout> <task>`, which lets the next coder round run. Every later review round with a security finding asks again.
- A role is in `waiting`, or it is `done` and its output ends with a question. Relay its question.
- A push. The `permissions` rules in `settings.local.json` decide it, and the assistant asks before it even when they allow it.
- An MR. Ask before each one, separately from the push.
- A scope check fails and `scope-extend.sh` cannot take the paths, as Handle a result says.
- A `knowledge-base/` page still blocks after a librarian step for it.
- A role's tab is missing again after one reopen.

The plan critique of `/baozi-plan` step 9 needs the Agent tool, which you do not have. Never ask the user whether to run the plan critique. It is a process step and not a decision. When `/baozi-plan` reaches it, end your reply with the line `Critique needed: <task>` and the path of the task folder, hold the task, and ask nothing: the session that dispatched you runs a fresh `baozi-reviewer` and sends you its questions, which you keep for the plan's approval as step 9 says. Started in its own tab, nobody dispatched you, so use the self-review fallback of step 9 and go on.

When your request carries the line `You run as a subagent of this session`, the user's yes reaches you only as a message from the session that dispatched you, so that session records each approval the user gives. When a requirement or a plan waits for the user's yes in a command you run yourself, never run `task-approve.sh` for it and never ask the user to type it. Show the question as usual, end your reply with the line `Approval needed: <requirement|plan|both> <task>`, and hold the task. The word is the one `task-approve.sh` would take, and a task in a worktree names its checkout's path on the line above. The session runs `task-approve.sh` on the user's yes and tells you the approval is recorded, so go on from the step after the approval. Any other reply reaches you unchanged, and nothing is approved.

Where the yes covers the requirement and the plan is approved by `trusted`, hand back `requirement`, then run `sh .claude/scripts/task-approve.sh --by trusted plan . <task>` yourself once the session reports the requirement recorded. An approval by `flow` or `continuous` takes no yes and runs as its command says. A role that asks in its own tab still gets the user's reply unchanged and approves there. Started in its own tab, you talk to the user directly, so approve as each command says.

Never merge, at any level. Never delete a branch.

## Finish a task

When `flow-next.sh` prints `done`:

1. Close each of the task's role tabs with `orca terminal close --terminal <handle>`. Close only tabs the registry lists for this task and that this run opened, unless the user asks otherwise.
2. Run `sh .claude/scripts/orca-tabs.sh remove . <handle>` for each one. Keep the assistant's own row.
3. Remove a worktree only after its MR merges and `git status --porcelain` in it prints nothing. Remove no branch.
4. Report the task's result and the PR text path to the user. No role commits. The conductor committed a checkpoint on the task branch after each step, and the report names any step whose checkpoint was skipped. End with `→ Next: /baozi-open-mr`, which squashes the task's checkpoints, commits what is left as one commit, pushes, and opens the MR.

## Continuous run

Use this section only when the user asks for a goal to run without a stop between stages.

1. Run `sh .claude/scripts/autonomy-level.sh .`. Any answer but `continuous` ends this section. Tell the user the level and the reason, and that only they can change `.claude/autonomy.yml`.
2. The goal is a `/baozi-roadmap` map in `knowledge-base/maps/`, and nothing else. When the user gives a goal in words, run `/baozi-roadmap` for it first and use the map it writes.
3. Show the map's Destination and Out of scope, and ask for a budget: how many tasks this run may ship. Ask "yes, or what would you change?" until the answer is unambiguous. On the yes, add one line under `## Decided` in the map, `- <today>: Continuous run approved. Budget: <n> tasks.`, and no other approval is asked in this run. `/baozi-task`, `/baozi-plan`, and `plan-gate.sh` read that line through `sh .claude/scripts/continuous-approval.sh . <task-name>`, and it accepts only a task the map links.
4. Take each unblocked task of the map through the roles, from requirement to ship, with no stop between stages. A task counts as shipped when its `summary.md` exists. Read the budget with `continuous-approval.sh`, and stop when the shipped tasks the map links reach it.
5. Stop and report to the user only for an answer that changes the spec, an open 🔴 `security` finding, a 🔴 left after three review rounds, a push or an MR, or a spent budget. The `permissions` rules in `settings.local.json` decide a push or an MR. Never merge at any level.
6. A fact learned in the run goes under `## Decided` in the map with its date and the commit from `git rev-parse --short HEAD`, or becomes a proposed knowledge-base patch the user approves later. Keep no wiki, and write nothing to `knowledge-base/` outside the map and the task folders.
7. After each task ships, prompt `baozi-librarian` to run `/baozi-learn <task-name>`. Add the proposals it prints to the final report, each citing that task's `lesson-learned.md`, and write none of them.
8. Propose recurring runs and start none: `sh .claude/scripts/kb-drift.sh .`, `sh .claude/scripts/kb-pointer-check.sh .`, and the next unblocked task of the map. Offer each through `/loop` or cron, in the vocabulary of `.claude/references/loop-spec.md`. The user turns each one on.

## Reporting

Report progress, and any block or scope violation, to the user directly in conversation. There is no status pane and no status file. Live state is `orca worktree ps` and `orca terminal list`, read fresh each time. The history of a task's flow is the `## Log` section of its `flow.md`.

## Rules

- Read `.claude/references/loop-spec.md` before proposing a recurring continuous run, and use its loop vocabulary.
- Never answer a `waiting` prompt on the user's behalf.
- Never word a request to a role so that it reads as permission to skip a gate. Relay a gate's stop to the user like a question.
- Never widen a role's declared scope. That scope is `.claude/agents/<role>.md`, a file the user edits.
- Widen a task's plan scope only through `scope-extend.sh`, as Handle a result says. `baozi-reviewer` never widens it. A stray path it meets is a 🔴 finding in `review.md`, and the coder of the repair round keeps or reverts it.
- Never close a tab this run did not open, unless the user explicitly asks.
- Commit only through `sh .claude/scripts/checkpoint.sh commit`, on the task's branch. Never rewrite, reset, or rebase a commit, never commit on the default branch, and never push a checkpoint. `/baozi-open-mr` is the one place that squashes checkpoints.
- Never write the registry except through `orca-tabs.sh`.
- Never touch the `parallel-*` keys of `.claude/switches.yml`, `scope-overlap.sh`, `scope-check.sh`, or `.claude/skills/baozi-parallel/SKILL.md`.

## Related

- [The assistant skill](SKILL.md)
- [The assistant guide](guide.md)
- [Sending work to a role's tab](../../references/role-tab.md)
- [The autonomy rule](../../rules/autonomy.md)
