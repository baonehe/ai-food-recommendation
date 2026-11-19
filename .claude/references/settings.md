# Baozi settings

> [!NOTE] Draft
> Created `2026-11-16` · Updated `2026-11-17`

<!-- -->

> [!SUMMARY]
> A project changes Baozi in `.claude/switches.yml`. `sh .claude/scripts/switches-init.sh .` creates it from `.claude/templates/switches.yml`, a key the file lacks keeps its default, and an upgrade never replaces it. `sh .claude/scripts/switches.sh .` prints every switch with its value and source.

Every yaml file Baozi ships is described here, so none of them carries a comment. `.claude/switches.yml` holds most keys. The sections from Command order on cover the other files. A setting in the environment wins over a file.

## Hooks and guards

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `disabled-hooks` | empty | hook names, comma separated | Hooks that do not run |
| `disabled-guards` | empty | names in `.claude/guards/` without `.md`, comma separated | Guard rules that do not apply |

### Hook names

| Hook | Runs | Effect |
| --- | --- | --- |
| `workflow-status` | session start, and a prompt that starts with `/baozi-` | Adds where the project stands and the next command |
| `code-map` | session start | Adds a map of the project's functions, up to `BAOZI_CODE_MAP_CHARS` characters |
| `kb-freshness` | after a write to a `knowledge-base/` page | Lists the pages that link to it and were not updated today |
| `task-dashboard` | after a write under `knowledge-base/tasks/` | Refreshes the task dashboard |
| `guard` | before Bash, Write, Edit, MultiEdit | Blocks a call that a rule in `.claude/guards/` matches |
| `scope-guard` | before Write, Edit, MultiEdit | Holds a building task to the file scope of its plan |
| `stop-gate` | when the session, `baozi-coder`, or `baozi-debugger` stops | Blocks the stop while a plan item is unticked |
| `format` | after Write, Edit, MultiEdit | Runs the `format one file` command of `knowledge-base/operations/commands.md` |
| `skill-usage` | before a Skill call | Appends the skill name to `skill-usage.tsv` in the Baozi home folder |
| `claude-write-guard` | before Write, Edit, MultiEdit | Refuses a write to a file `.claude/MANIFEST` lists |

`claude-write-guard` runs only when the project wires it in `.claude/settings.local.json`. The shipped `settings.json` does not.

## Flow

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `preset` | empty | `quick-fix`, `feature`, `bug` | Flow a new task starts from. Empty lets the conductor guess from the request |
| `loop-on` | `red` | `red`, `yellow` | Review findings that send a task back, see below |
| `repair-role` | `baozi-coder` | `baozi-coder`, `baozi-planner` | Who a review round goes back to, see below |
| `planner-decides` | `yes` | `yes`, `no` | Whether the planner settles a repair round alone, see below |
| `clear-after` | empty | role names, space separated | Roles whose Orca tab gets `/clear` once their step is recorded |
| `critique-rounds` | `2` | whole number, at least 1 | Fresh-reviewer critiques `/baozi-plan` runs on a plan before it asks for approval |
| `dispatch` | `tabs` | `tabs`, `subagent` | Where a role's work goes, see below |

### loop-on

`red` sends a task back after review only for an open red finding. `yellow` sends it back for an open yellow finding too.

### repair-role

`baozi-coder` fixes the code. `baozi-planner` writes the next plan version first, then the coder builds it.

### planner-decides

`yes` lets the planner answer each finding itself and approve its `plan.vN` in a repair round, unless the new plan adds a path to the scope of the newest `plan.vN` the user approved that `scope-extend.sh` did not record. The first plan always waits for the user's yes.

### clear-after

Accepts `baozi-librarian`, `baozi-planner`, `baozi-coder`, `baozi-tester`, `baozi-debugger`, `baozi-reviewer`, and `baozi-shipper`.

### dispatch

`tabs` sends each role's work to its Orca tab. `subagent` sends it to an Agent tool subagent, even inside Orca.

## Quick change

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `max-files` | empty | whole number | Most files `/baozi-quick-change` may change before its gate refuses. Empty sets no limit |
| `sensitive-domains` | `security data` | `security`, `api`, `data`, `accessibility`, the areas in `.claude/scripts/risk-areas.tsv` | Risk areas where the gate refuses a diff that touches one. Empty allows every area |

`sensitive-domains` is space separated.

## Plane

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `plane-project` | empty | project identifier, such as `AIPER` | Plane project `/baozi-plane` works against. Empty stops the command |
| `plane-source` | `baozi` | any text | The `external_source` stamped on every work item and comment the command writes |
| `plane-state-backlog` | `Backlog` | a Plane state name | State for a task that is specified, drafted, blocked, or on hold |
| `plane-state-todo` | `Todo` | a Plane state name | State for a planned task |
| `plane-state-in-progress` | `In Progress` | a Plane state name | State the user moves a planned task to |
| `plane-state-review` | `Review` | a Plane state name | State the user moves a task to when its MR is ready |
| `plane-state-done` | `Done` | a Plane state name | State for a learned task |

### plane-source

When the value is `baozi`, sync also finds a work item stamped `baoos`, the default before 5.0.0. Changing the value in a project that already synced makes sync miss its work items.

## Backlog

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `backlog-kind` | `github` | `github`, `gitlab` | Where `/baozi-plane backlog` pulls open issues from |
| `backlog-location` | empty | `owner/repo`, or a GitLab `group/project` path | Repository to pull from. Empty stops the pull |

## Pages

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `pages-dir` | `docs` | project-relative folder | Folder Baozi writes HTML pages to, such as review pages |

`pages-dir` is refused when it is empty, absolute, holds `..`, or lies inside `.claude/`.

## Parallel

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `parallel-mode` | `manual` | `manual`, `subagent`, `orca` | How `/baozi-parallel` dispatches tasks, see below |
| `parallel-kind` | `claude` | an agent CLI command | Agent CLI each Orca terminal runs. Read only when `parallel-mode` is `orca` |

### parallel-mode

- `manual` prints the safe task list and stops.
- `subagent` dispatches one background `baozi-coder` agent per task.
- `orca` opens an Orca terminal per task and sends it `/baozi-implement <task>`. Outside an Orca terminal it falls back to `manual`.

## Autonomy

`.claude/autonomy.yml` is the project's own file, copied from `.claude/templates/autonomy.yml`. Only the user sets it, and an upgrade never replaces it.

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `level` | `guided` | `guided`, `trusted`, `continuous` | How much Baozi decides without asking, see below |

### level

`guided` makes every plan wait for the user's yes.

`trusted` approves a trivial or small plan together with its requirement, without a second yes. It needs a filled `knowledge-base/TESTING.md` whose Handover checklist gives a pass condition in every row. Without that, the level reads as `guided`.

`continuous` lets `baozi-conductor` run a `/baozi-roadmap` map without a stop between requirement, plan, build, test, review, and ship.

It needs the same `TESTING.md` as `trusted`, and a map whose `## Decided` holds the user's one approval of its Destination, Out of scope, and a budget in tasks.

It stops for an answer that changes the spec, an open 🔴 security finding, a 🔴 left after three review rounds, a push or an MR, and a spent budget. It never merges.

## Plan entries

A `plans.yml` lists plans under a `plans:` key, copied from `.claude/templates/plans.yml`. `sh .claude/scripts/plans-status.sh <plans.yml>` reads it.

| Key | Required | Meaning |
| --- | --- | --- |
| `file` | yes | Path of the plan, relative to the directory of the `plans.yml`. Each entry starts with `- file:` |
| `title` | no | What the plan delivers, in a few words. Printed beside the plan's state |
| `created` | no | Date the plan was created, as `YYYY-MM-DD`. For the reader, the script does not use it |
| `deliverable` | no | The thing that exists once the plan is done. For the reader, the script does not use it |
| `note` | no | Why the plan waits, such as a decision it is blocked on. Printed after a warning mark |

## Command order

`.claude/workflow.yml` lists every command under `commands:`. No script parses it, and `baozi-help` reads it to explain the order. Baozi owns the file, and an upgrade replaces it.

| Key | Meaning |
| --- | --- |
| `name` | The command, such as `baozi-plan`. Each entry starts with `- name:` |
| `produces` | What the command writes |
| `phase` | `setup` or `task`. Only a command on the task chain has it |
| `sp` | A skill or a file the command follows as its method |
| `chain` | `false` when the command sits off the task chain. A command on the chain leaves it out |
| `why` | Why the command sits off the chain |
| `resumes` | The command the task continues with once this one is done |

## Task steps

`knowledge-base/tasks/<task>/steps.yml` is copied from `.claude/templates/task-lifecycle/steps.yml`. Each line is `<step>.<field>`, for the steps requirement, plan, implement, debug, test, review, ship, and learn.

| Key | Default | Meaning |
| --- | --- | --- |
| `<step>.skipped` | `no` | `yes` marks the step as skipped by the user |
| `<step>.reason` | empty | Why the step is skipped. A skip with no reason does not count |
| `<step>.status` | absent | The Document Status word of the step's file, such as `Agreed`, `Pass`, or `Merged` |

Only `sh .claude/scripts/task-step.sh --set` writes a `<step>.status` line, and Baozi never writes a skip.

## Written paths

`baozi/written-paths.tsv` under the directory `git rev-parse --git-dir` prints lists who wrote each untracked file while a task was active. Each checkout has its own, a linked worktree included, and git never tracks it.

`scope-guard-hook.sh` appends a line before each Write, Edit, or MultiEdit of such a file, and adds no second line for the same path and owner. The file has no header.

| Column | Meaning |
| --- | --- |
| 1 | Path relative to the checkout root |
| 2 | `session_id` of the session that wrote it, or `-` |
| 3 | The session's task, one line per task, or `-` for a session that is no role of an active task |

The two scope check scripts leave out an untracked path only when a line with owner `-` lists it and no line names the checked task. They print each such path once as `Written outside this task`. Every other path is checked as before.

- A file made with a Bash redirect, `cp`, or `mv` never reaches the hook, so it has no line and is checked.
- No switch turns the record off. Turning the `scope-guard` hook off stops new lines.

## Developer feedback

`$BAOZI_HOME/feedback.yml`, by default `~/.baozi/feedback.yml`, is copied from `.claude/templates/developer/feedback.yml` on first use. It sits outside every project.

| Key | Default | Meaning |
| --- | --- | --- |
| `project` | empty | Plane project identifier that receives feedback work items. Empty refuses every entry |
| `state` | `Todo` | Plane state a new feedback work item starts in |

## Orca tabs

`.claude/agents/orca-tabs.yml` has one slot per agent that gets a tab, which are `baozi-conductor` and each role `clear-after` accepts. `orca-tabs.sh` creates it, and it stays out of git because a tab id belongs to one machine.

| Key | Default | Meaning |
| --- | --- | --- |
| `<agent>` | empty | Id of the agent's open Orca tab. Empty means the agent has no tab yet |

Only `sh .claude/scripts/orca-tabs.sh` writes the file. The developer may read and edit it.

## Environment variables

| Name | Default | Meaning |
| --- | --- | --- |
| `BAOZI_DISABLED_HOOKS` | unset | Same names as `disabled-hooks`. Wins over the file when it is not empty |
| `BAOZI_DISABLED_GUARDS` | unset | Same names as `disabled-guards`. Wins over the file when it is not empty |
| `BAOZI_CODE_MAP_CHARS` | `2000` | Size limit of the code map in characters. `0` or a non-number adds no map |

## Related

- [The switches template](../templates/switches.yml)
- [The autonomy template](../templates/autonomy.yml)
- [The plans template](../templates/plans.yml)
- [The script that lists every switch](../scripts/switches.sh)
