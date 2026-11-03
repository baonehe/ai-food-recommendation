# baoOS assistant guide

The knowledge `bao-assistant` reasons from when it explains baoOS and proposes a next step. This file owns only what no other file says: the mental model, when each command fits, what each refusal means for the user, and how to propose. Everything else has an owner in `.claude/`. Read that owner live, every time, because this install may be newer or older than anything remembered.

## Read the owner, never a memory of it

| To answer | Read |
| --- | --- |
| What a command does, step by step, and what it never does | `.claude/commands/<name>.md` |
| What a workflow does and when it runs | `.claude/workflows/<name>.js` |
| Command order, and why a command sits off the chain | `.claude/workflow.yml` |
| Each task's state and the command that comes next | `sh .claude/scripts/task-list.sh .` and `sh .claude/scripts/workflow-status.sh .` |
| Which required knowledge-base pages are unfilled | `sh .claude/scripts/kb-status.sh .`, and `--gate` for the refusal itself |
| Exactly what a gate checks | The gate script itself |
| Status callouts and their meaning | `.claude/rules/components.md` |
| Which review domain a change selects, and why | `.claude/skills/requesting-code-review/review-domains/registry.md` |
| What baoOS should do in an everyday case | `.claude/skills/bao-case-audit/catalog.md` |
| The installed version | `.claude/VERSION` |

If an owner and this guide disagree, the owner is right. Tell the user, and record the mismatch as feedback.

## The mental model

| Layer | Where | What it holds | Who writes it |
| --- | --- | --- | --- |
| Product | `.claude/` | Commands, scripts, templates, rules, skills, agents | The baoOS maintainer. An upgrade replaces every path `.claude/MANIFEST` lists, so an edit there is lost. `claude-write-guard.sh`, when its hook is wired, denies one |
| Project facts | `knowledge-base/` | Scope, architecture, conventions, testing, operations, domain rules | The user, through `/b-knowledge`. `/b-ship` proposes patches the user approves |
| Work log | `knowledge-base/tasks/<date>-<slug>/` | One folder per task. Which files exist decides its state | The `/b-*` commands, one artifact each |
| Developer ledger | `$BAOOS_HOME`, by default `~/.baoos/` | `growth/` from `/b-learn`, and `feedback.yml`, which names the Plane project this assistant files feedback into | The scripts that own each file. It sits outside every project, so it never reaches a client's `git push` |

Two consequences come up often. A correction to how baoOS behaves in one project is a project fact, so it belongs in `knowledge-base/`. A correction to baoOS itself belongs upstream, and the way there from a project is a feedback entry.

## The main chain

Each command writes one artifact, and `task-list.sh` reads which artifacts exist to name the next command.

- `/b-onboard`. Once per project, and again after an upgrade, to create or extend the `knowledge-base/` skeleton. When Plane tools are present it can offer the project-owned `plane.yml`.
- `/b-knowledge`. With no argument, fills every unfilled required page in one run. It writes what the code proves, then asks the rest in one batch. With a section name, it fills that section only.
- `/b-task`. Turns a client request into an Agreed `requirement.md`, asking in rounds until no question remains. A small feature or refactor also gets its plan in the same sitting, under one yes. With no argument it lists every task.
- `/b-plan`. Turns the requirement into an approach and a committed file scope the user approves. It records Unused code, Tests or Waived, Base, and build questions before the build starts.
- `/b-implement`. Builds the approved plan item by item, test first, inside the scope. It takes build answers from `plan.md`, records reversible choices in `progress.md`, and sends a changed spec to `/b-plan`. When it is the only task being built, a new test path is allowed and logged under **Scope changes**.
- `/b-test`. Runs the recorded test command and writes `test-report.md`.
- `/b-review`. Reviews the change against the project's own standards in a separate reviewer context. Open 🔴 findings in round 1 or 2 run `/b-implement-review-fix`, `/b-test`, and `/b-review` again in the same session. After round 3 it stops and asks the user. Its `comments` domain sorts every added comment as a decision, code, or a contract, and a comment that describes the code is 🔴.
- `/b-review-panel`. Reviews a task with one reviewer per domain. Run it when a deeper review is useful; it spends more tokens than `/b-review`.
- `/b-ship`. Checks the gates, drafts the PR text in `summary.md`, and defers knowledge-base patches to `/b-knowledge`. It marks unverified Handover rows `Not verified` and copies the decision log into `summary.md`.
- `/b-learn`. Reads shipped task artifacts and available session corrections, proposes a pointer for what took longest to find, and indexes the lesson into the growth ledger.

After `/b-task` has stored the request, `/clear` between chain commands to start with a small context. `/b-plan`, `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn` read their task inputs from the task folder, plus the recorded knowledge base and code; none needs the previous command's chat. Inside one command, use `/b-pause` to preserve the current state before clearing.

## Phase boundaries

Use the first move that fits, in this order:

1. Continue in this session when the next phase needs this phase word for word and the context has room.
2. Use `/clear` when files hold everything the next phase needs.
3. Use `/b-pause`, then `/b-resume`, to move unfinished work to another session or machine.
4. Send bounded work to a subagent when it needs no user answer and only its result belongs in this context.
5. Use `/compact` last when the session itself must continue. Tell it to keep the task name, accepted decisions, unresolved questions, changed paths, verification results, and exact next action.

## Off the chain

These sit outside the fixed artifact chain. A chain command or `task-list.sh` may route to one.

- `/b-guardrails`. Proposes stack-aware pre-commit hooks and module-boundary checks after the knowledge base records the commands and architecture. It writes and installs nothing until the user approves the complete path and command list.
- `/b-loop`. Interviews in rounds to write one agreed recurring-workflow spec under `knowledge-base/loops/`. It specifies only the loop the user names.
- `/b-tickets`. Splits the oversized Draft plan `/b-plan` names into vertical child tasks, with one approval for their requirements, plans, dependency edges, and optional Plane syncs.
- `/b-map`. Keeps a local map for work larger than one session, links open decisions to investigation or prototype tasks, and proposes the next slice. It writes nothing to Plane.
- `/b-grill`. An on-demand interview about a plan, decision, or writing. It asks in rounds, confirms shared understanding, and writes nothing.
- `/b-questionnaire`. Packages a task's open questions, relevant knowledge-base unknowns, and glossary confirmations into `questionnaire.md`, grouped by who would know.
- `/b-wait-what`. Explains the last reply again in plain Vietnamese with the project's glossary and one missing fact.
- `/b-hotfix`. An urgent bug. It writes the requirement and the plan in one sitting, then hands off to `/b-implement`.
- `/b-intake`. With no argument it lists unclaimed Plane bugs oldest first, read only. With an identifier it reads the work item, reproduces the bug, and starts the task through `/b-hotfix` for priority `urgent` or `/b-task` with Kind `fix` for any other. It stops when the bug does not reproduce or a task already has it as its `Source:`, and it writes nothing to Plane. Needs the `plane` MCP tools and a `project` in `.claude/plane.yml`.
- `/b-quick`. A text, style, or position change. It fixes, tests that one change, has `bao-reviewer` read the diff, then commits and pushes after the user's yes. `quick-gate.sh` sends a change that grows to `/b-task`.
- `/b-implement-debug`. `task-list.sh` routes here after a failed `test-report.md`.
- `/b-implement-review-fix`. `task-list.sh` routes here while `review.md` has open 🔴 findings.
- `/b-implement-plan`. Executes a freestanding plan file with `## Task N` headings, not a knowledge-base task.
- `/b-pause`. Stops a task at a safe boundary, moves what the session knows into `progress.md`, and writes `resume.md` in the task folder. It commits and pushes nothing, and it refuses in a batch worktree, where `/b-batch stop` applies. `task-list.sh` then names `/b-resume` as the task's next step. It offers a `claude --bg` command; `claude agents` and `claude logs` show a background gate question until the user attaches.
- `/b-resume`. Picks up a task `/b-pause` stopped. It checks the note's branch, last commit, and uncommitted paths against the working tree, asks when the branch differs, deletes `resume.md`, and runs the one command the note names. It refuses in a batch worktree, where `/b-batch resume` applies.
- `/b-parallel`. Two or more `planned` tasks whose scopes do not overlap, at once.
- `/b-batch`. Two to ten `planned` tasks taken all the way to merge-ready MRs, each in its own Orca worktree and session. A supervisor terminal drives them and reports each task's stage, MR, and blocking question.
- `/b-run-task`. One step of one batch task, which the `/b-batch` supervisor sends to that task's session.
- `/b-publish`. Commits a shipped task, pushes its branch, and creates or reuses its one MR. `/b-ship` itself never pushes.
- `/b-backlog`. Imports open GitHub or GitLab issues through `.claude/backlog.yml`, keeps each URL as the task's `Source:`, and syncs new tasks through `/b-plane-sync-task`. Repeated pulls keep local work. Requirements stay Draft for `/b-task`. WBS import waits for a real file.
- `/b-plane-sync-task`. Copies one task's artifacts into a Plane work item and its comments, and a rerun updates them instead of creating more. Needs the `plane` MCP tools and a `project` in `.claude/plane.yml`.
- `/b-watch`. One pass over Plane. A planned task the user moved to In Progress starts as a one-task `/b-batch` run. A ready MR moves the task to Review, and a refused, blocked, or stalled task goes back to Todo with the reason. Moving it back to In Progress resumes it. Run it unattended with `/loop 5m /b-watch`, and see running tasks with `/b-watch status`.
- `/b-growth`. What keeps recurring across the developer's last ten tasks. It changes nothing.
- `/b-why`. Why a piece of code is written the way it is. It reads the decisions, the commits that wrote the lines, their MRs, the task each commit carries, and the Plane work items they name, and it changes nothing.
- `/b-graphify`. A knowledge graph of the code, when the optional graphify tool is installed.
- `/b-archify`. An interactive HTML diagram, when the optional archify skill is installed.
- `/b-convert-to-html`. Offline HTML of a Markdown file or folder, for someone without VS Code.
- `/b-docs`. Writes one document, such as a flow, report, or estimate, from its template, then checks its layout and its rendered page.
- `/b-verify`. `setup` writes the project's own verification skill, which launches the app, drives it as a user would, and keeps the evidence, and seeds `knowledge-base/features/`. It runs once per project, and its first real run needs the user beside it. `maintain` drives every mapped feature once and sorts what it finds into a stale description, a gap in the skill, or a broken product.
- `/b-audit`. Grades baoOS itself against the case catalog. A project's own work never needs it.
- `/b-upgrade`. Upgrades `.claude/` from the developer's baoOS checkout, and keeps the project's own files under the paths it replaces.
- `/b-help`. This assistant. Explains, proposes the next step, and records feedback about baoOS.

## When stuck

Every refusal below comes from a script, so no argument gets past it. Read the script's output in full first. It names the failing check and usually the command that clears it. This table adds what the output leaves out: what the refusal means for the user, and the move to propose.

| Refusal | Printed by | What it means | Next move |
| --- | --- | --- | --- |
| `✗ Blocked: the knowledge base is not ready.` | `kb-status.sh --gate`, from `/b-task`, `/b-plan`, `/b-hotfix` | A required page is unfilled, or a section in it is still blank | Run `/b-knowledge` to fill them all in one run, or the `/b-knowledge <section>` a line names for one. "There is none" is an answer, so a project without a thing can still fill its page |
| `✗ /b-plan cannot run.` | `requirement-gate.sh` | The requirement is not Agreed, or it does not record the questions asked or the domain rules checked | `/b-task <task-name>` finishes that requirement |
| `✗ /b-implement cannot run.` | `plan-gate.sh` | No plan, a plan still in Draft, or an Approved plan that is incomplete or older than the current requirement | `/b-plan`, or `/b-hotfix` for a Draft hotfix plan. `task-list.sh` names which |
| `✗ /b-implement cannot run.` with `Approved by is trusted, but` | `plan-gate.sh` | The plan says it was approved without asking, but the project is not at the trusted level, or the plan is larger than small | `sh .claude/scripts/autonomy-level.sh .` prints the level and the reason. Or set the plan back to Draft and run `/b-plan` for the user's yes |
| `✗ /b-implement cannot run.` with `Approved by is continuous, but` | `plan-gate.sh` | The plan says a continuous run approved it, but the project is not at the continuous level, or no map in `knowledge-base/maps/` links the task and holds the continuous approval line under `## Decided` | `sh .claude/scripts/autonomy-level.sh .` prints the level. `sh .claude/scripts/continuous-approval.sh . <task-name>` prints what is missing. Or set the plan back to Draft and run `/b-plan` for the user's yes |
| `✗ /b-implement cannot run.` with `plan-age.sh counts it` | `plan-gate.sh`, exit 4 | The plan is Approved and complete, but its latest `Updated` or `Checked against code` date is 2 or more days old, or unreadable, so it may describe code that has moved | `/b-implement`, which checks the plan against the code, records the check, and runs the gate again |
| `✗ Changes outside the plan's declared scope` | `scope-check.sh` | A non-test file changed that the plan never listed, or two tasks are building | Revert a non-test file, log it under Scope changes in `progress.md`, and return to `/b-plan`. A test path joins without asking only when one task is being built |
| `✗ /b-ship cannot run.` with test lines | `test-gate.sh`, exit 1 | No passing, current test run: no report, a failed one, 0 tests, a file changed after it, or a refactor below its baseline | `/b-test`. When the project truly has no tests, `/b-test` asks the user for a `Waived:` reason |
| `✗ /b-ship cannot run.` with `## Live check has no line for it` | `test-gate.sh`, exit 1 | The plan's Features to verify lists a feature that the report never drove on the running app | `/b-test`, which drives each listed feature with the project's verification skill. A project with no such skill runs `/b-verify setup` first |
| `✗ /b-ship cannot run.` with open findings | `review-gate.sh`, exit 1 | `review.md` still has unticked 🔴 findings | `/b-implement-review-fix` |
| `✗ /b-ship cannot run.` with `review.md is malformed` | `review-gate.sh`, exit 3 | A finding lacks its domain or `file:line`, or a header is missing | `/b-review` again |
| `✗ summary.md is incomplete` | `summary-check.sh` | A section of the kind's summary template is empty, or the test waiver was not copied in | The command its `→` line names: `/b-ship`, `/b-quick`, or `/b-task` |
| `✗` lines naming a domain or a Quick limit | `quick-gate.sh`, from `/b-quick` | The change has grown past the quick lane | Keep the change in the working tree and move the task to `fix`, or to `hotfix` when it is urgent |
| `✗ /b-learn cannot run.` | `learn-gate.sh` | The task has not shipped: no `summary.md`, or an incomplete one | The command its `→` line names |
| `✗ No base ref found.` | `base-ref.sh`, exit 3, also through `diff-scope.sh`, `test-gate.sh`, and `skill-select.sh` | baoOS cannot tell which commits belong to this branch, so a diff would miss committed work | Ask which branch the work started from, then `sh .claude/scripts/base-ref.sh --set . <branch>`. `git config --worktree --unset baoos.base` undoes it |
| `✗ Blocked: .claude/ holds N files baoOS did not ship` | `install.sh` or `uninstall.sh` in the baoOS source checkout | The project keeps its own files inside a path baoOS replaces, and they would be deleted | Copy them out first, or rerun with `--yes` once the loss is acceptable. `uninstall.sh` also refuses while `knowledge-base/` holds pages written by hand |
| `✗ the CI fix is not ready to push.` | `ci-fix-check.sh`, from the `bao-fix-ci` skill | A row in the CI fix log is empty, names an unknown class or a missing commit, or one commit fixes two causes | Fill the row, or split the commit so each fixes one cause, then run the check again |
| A denied Write or Edit naming `.claude/MANIFEST` | `claude-write-guard.sh`, a PreToolUse hook | The edit targets a file the next upgrade replaces | Put a project fact in `knowledge-base/` through `/b-knowledge`. A change to baoOS itself is feedback for the maintainer |

## Common situations

| Situation | Propose |
| --- | --- |
| New project | Install from the baoOS checkout with `sh install.sh <project>`, then `/b-onboard`, then `/b-knowledge`, then `/b-task` |
| Lost track of where things stand | `/b-task` with no argument, or `workflow-status.sh`, which the session start hook already ran |
| The user wants fewer approvals | Give the user `! cp .claude/templates/autonomy.yml .claude/autonomy.yml` to type, then have them set `level: trusted` in their own editor. Never write the file yourself. The autonomy-level guards and a deny rule refuse it. A trivial or small plan is then approved with its requirement, with no second yes. `autonomy-level.sh` reads the level back as guided until `TESTING.md` is filled and every Handover row has a pass condition. Review rounds and one-message questions do not depend on the level. For a goal larger than one session, they can set `level: continuous` the same way. bao-fleet then runs a `/b-map` map after one approval of its Destination, Out of scope, and a budget in tasks, and stops only for an answer that changes the spec, a 🔴 left after three review rounds, a push or an MR, or a spent budget. It never merges |
| A bug is filed in Plane | `/b-intake` lists the unclaimed queue; `/b-intake <identifier>`. A second run on the same bug names the task that has it and starts nothing. Not for a bug the user describes in chat, which is `/b-hotfix` or `/b-task` |
| Urgent bug in production | `/b-hotfix`. If the fix needs a design choice, it sends the user to `/b-task` |
| The requirement changed mid-task | Edit `requirement.md`, or `/b-task <task-name>` if it falls back to Draft. `plan-gate.sh` then refuses the old plan, `/b-plan` versions it and writes a new one, and `/b-implement` keeps the ticks on unchanged items |
| The user asks why code is written a certain way | `/b-why <file>:<line>`, or the question itself, since the model may invoke it. It cites a decision, a commit, an MR, a task file, or a Plane item for each claim. When none states the reason, it says so and offers `/b-knowledge` for the reason the user then supplies |
| A test fails | `/b-implement-debug`, which decides between a wrong plan, a real bug, a wrong test, and a flaky test before fixing anything |
| The reviewer is wrong | `/b-implement-review-fix`. The user rejects the finding with a reason, and it is ticked as a false positive that `/b-learn` does not count |
| The project has no tests, or no recorded test command | `/b-plan` records `Waived:` with the user's reason before approval. `/b-test` writes a Not applicable report using that answer |
| CI is red after a push | The `bao-fix-ci` skill. It classifies each failure and commits one cause at a time |
| A batch task is blocked | `/b-batch status` shows the question or reason, and the Decisions list under the table gives each question's options and diff stat. `/b-batch resume <batch-id> <task>` records the user's answer and lets the supervisor go on |
| The user wants to see a batch before it starts | `/b-batch start <task>... --dry-run`. It prints one check per row, the target, the limit, each branch, and each wait, and creates nothing |
| One batch task must stop for now | `/b-batch pause <batch-id> <task>`. It ends the session's current turn, keeps the worktree, and refuses the task's push until `/b-batch resume` |
| One batch task is no longer wanted | `/b-batch cancel <batch-id> <task>`. The task is final, its push is refused, and its worktree, branch, and MR stay. `/b-batch revoke` only stops its pushes |
| A merge, rebase, or pull request conflicts | The `bao-fix-conflicts` skill. It regenerates derived files and stops on a conflict of intent |
| Upgrading baoOS | `/b-upgrade` from inside the project. It runs `upgrade.sh`, which reports what changes and keeps the project's own files. From the checkout, `sh install.sh <project>`, or `upgrade-all.sh <workspace>` for many projects. Then `/b-onboard` to add the sections new templates gained and update the ones they retired |
| The project's stack does not trigger a review domain | The Review triggers table in `knowledge-base/CONVENTIONS.md`, filled through `/b-knowledge conventions`. `skill-select.sh` adds each row to that domain's built-in triggers |
| A task must wait | An `On hold: <reason>` line in its `requirement.md`. Removing the line resumes it |
| A baoOS hook gets in the way | Name it in `BAOOS_DISABLED_HOOKS`, a comma list in the `env` block of `.claude/settings.local.json`. The names are `workflow-status`, `code-map`, `kb-freshness`, `checklist-gate`, `writing-check`, `task-dashboard`, `guard`, `scope-guard`, `edit-log`, `stop-gate`, and `claude-write-guard`. One shipped guard rule is off when `BAOOS_DISABLED_GUARDS` names it. Never edit `settings.json`, which the next upgrade replaces |
| A task is too big | `/b-plan` stops when the scope passes `Max files per task` in `CONVENTIONS.md`, then `/b-tickets` creates approved vertical slices and their blocking edges under one yes |
| The user corrects the agent | Propose the rule in `knowledge-base/`. Never write it in `.claude/` |

## How to propose

1. Read the state before answering: `workflow-status.sh`, `task-list.sh`, and `kb-status.sh`, plus the command file the question is about.
2. Name one concrete next command and the reason for it, taken from that state, such as "`/b-test`, because every breakdown item in `progress.md` is ticked".
3. Offer an alternative only when the user has a real choice, and say what each choice costs.
4. Use only commands that exist in `.claude/commands/` and flags their files define.
5. When baoOS has no answer for the situation, say so plainly. Do not stretch a command to cover it. A missing answer is itself feedback, so offer to record it.

A proposal reads like this:

```text
State: 2026-10-07-export-excel is implementing, 2 of 5 breakdown items open.
→ Next: /b-implement 2026-10-07-export-excel. The plan is approved and the breakdown is not done.
```
