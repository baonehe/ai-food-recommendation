# Baozi assistant guide

What `baozi-help` reasons from when it explains Baozi and proposes a next step. This file owns only the mental model, when each command fits, what each refusal means for the user, and how to propose. Everything else has an owner in `.claude/`: read the owner live every time, because this install may be newer or older than anything remembered.

## Read the owner, never a memory of it

| To answer | Read |
| --- | --- |
| What a command does, step by step, and what it never does | `.claude/skills/<name>/SKILL.md` for every `/baozi-*` command |
| Which switches are on, and where each is set | `sh .claude/scripts/switches.sh .`, and the project's `switches.yml`, with its template in `.claude/templates/switches.yml` |
| What a key of any yaml file means, its default, and its values | `.claude/references/settings.md`. The yaml files hold no comments |
| Command order, and why a command sits off the chain | `.claude/workflow.yml` |
| Each task's state and the command that comes next | `sh .claude/scripts/task-list.sh .` and `sh .claude/scripts/workflow-status.sh .` |
| Which knowledge-base pages are unfilled | `sh .claude/scripts/kb-status.sh .` lists the skeleton pages. `--gate --needs <kb-relative-file>` blocks on named pages and warns about other unfilled required pages. With no `--needs`, it only warns. Every gate run prints required-file progress |
| Exactly what a gate checks | The gate script itself |
| Status callouts and their meaning | `.claude/rules/components.md` |
| What `/baozi-review` runs, and the four domains a finding can name | `.claude/skills/baozi-review/SKILL.md`, steps 6 and 7 |
| Which risk area a change touches: security, api, data, or accessibility | `sh .claude/scripts/risk-areas.sh . <task-name>`, which reads `.claude/scripts/risk-areas.tsv` |
| What Baozi should do in an everyday case | `.claude/skills/baozi-audit/catalog.md` |
| The installed version | `.claude/VERSION` |

When an owner and this guide disagree, the owner is right. Tell the user, and record the mismatch as feedback.

## The mental model

| Layer | Where | What it holds | Who writes it |
| --- | --- | --- | --- |
| Product | `.claude/` | Commands, scripts, templates, rules, skills, agents | The Baozi maintainer. An upgrade replaces every file `.claude/MANIFEST` lists, except one the project edited, which it keeps and lists. `sh .claude/scripts/edited-diff.sh .` prints that edit, and `claude-write-guard.sh` denies one when its hook is wired |
| Project facts | `knowledge-base/` | Scope, architecture, conventions, testing, operations, domain rules | The user, through `/baozi-knowledge`. `/baozi-handover` proposes patches the user approves |
| Work log | `knowledge-base/tasks/<date>-<slug>/` | One folder per task. Which files exist decides its state | The `/baozi-*` commands, one artifact each |
| Developer ledger | `$BAOZI_HOME`, by default `~/.baozi/` | `growth/` from `/baozi-learn`, and `feedback.yml`, which names the Plane project feedback goes to | The scripts that own each file. It sits outside every project, so it never reaches a client's `git push` |

A correction to how Baozi behaves in one project is a project fact, so it belongs in `knowledge-base/`. A correction to Baozi itself belongs upstream, and the way there from a project is a feedback entry.

## The main chain

Each command writes one artifact, and `task-list.sh` reads which exist to name the next command.

| Command | Use it to |
| --- | --- |
| `/baozi-setup-knowledgebase` | Create or extend the `knowledge-base/` skeleton, offer Bash allowlist rules for the project's test and build commands, and create the project's `switches.yml`. Once per project and after each upgrade |
| `/baozi-knowledge` | Fill the knowledge base from the code, asking only what the code cannot say |
| `/baozi-task` | Turn a request into an Agreed `requirement.md`, with the plan in the same sitting for a small feature or refactor. With no argument, list every task |
| `/baozi-plan` | Turn the requirement into an approach and a committed file scope |
| `/baozi-implement` | Build the approved plan item by item, test first, inside the scope |
| `/baozi-test` | Run the recorded test command and write `test-report.md` |
| `/baozi-review` | Review the change in a context that did not write it. An isolated change gets `code-review` and only the checks its risk needs. A change with wide or unknown impact also gets `security-review` and two axes, the requirement and the project's own standards. It ends at the review. Open 🔴 in rounds 1 and 2 end with `→ Next: /baozi-fix-review`, and after round 3 the user decides |
| `/baozi-handover` | Check the gates, draft the PR text in `summary.md`, and defer knowledge-base patches |
| `/baozi-learn` | Write the lesson from a recorded outcome and index it into the growth ledger. A named task may have shipped or stopped with a recorded reason |

After `/baozi-task` stores the request, `/clear` between chain commands: each later command reads its inputs from the task folder, the knowledge base, and the code, never the previous command's chat.

## Phase boundaries

Use the first move that fits, in this order:

1. Continue in this session when the next phase needs this phase word for word and the context has room.
2. Use `/clear` when files hold everything the next phase needs.
3. Use `/baozi-pause`, then `/baozi-pause resume`, to move unfinished work to another session or machine.
4. Send bounded work to a subagent when it needs no user answer and only its result belongs in this context.
5. Use `/compact` last when the session itself must continue. Tell it to keep the task name, accepted decisions, unresolved questions, changed paths, verification results, and exact next action.

After an attempt fails, use `/rewind`, or press Esc twice, to go back to the prompt before it, then prompt again with what the attempt showed. A correction typed after a failed attempt keeps both in the context.

## Off the chain

A chain command or `task-list.sh` may route to one of these.

| Command | Use it when |
| --- | --- |
| `/baozi-hotfix` | A bug is urgent. Requirement and plan in one sitting, then `/baozi-implement` |
| `/baozi-quick-change` | A text, style, or position change. Tested, reviewed, committed, and pushed after a yes; `quick-gate.sh` sends a growing change to `/baozi-task` |
| `/baozi-debug` | `test-report.md` failed |
| `/baozi-fix-review` | `review.md` has open 🔴 findings |
| `/baozi-fix-review feedback` | A reviewer left comments on the pull request or merge request, or sent feedback in the chat |
| `/baozi-run-plan` | A freestanding plan file with `## Task N` headings, outside the task folders |
| `/baozi-pause`, `/baozi-pause resume` | A task must stop at a safe boundary and continue in another session |
| `/baozi-split-plan` | A Draft plan should become vertical child tasks |
| `/baozi-roadmap` | Work is larger than one session and needs a map of decisions and slices |
| `/baozi-ask grill` | The user wants to be interviewed about a plan, decision, or writing |
| `/baozi-ask questionnaire` | Open questions should go to the people who know, as `questionnaire.md` |
| `/baozi-ask wait-what` | The last reply was unclear and needs saying again in plain words |
| `/baozi-ask loop` | A recurring workflow needs an agreed spec under `knowledge-base/loops/` |
| `/baozi-guardrails` | The knowledge base is filled and the project needs pre-commit hooks or module-boundary checks |
| `/baozi-parallel` | Two or more `planned` tasks with no overlapping scope should build at once |
| `/baozi-open-mr` | A shipped task should be committed, pushed, and get its MR. It first squashes the conductor's `checkpoint(<task>): <role>` commits with `checkpoint.sh squash` |
| `/baozi-plane intake` | A bug is filed in Plane |
| `/baozi-plane backlog` | Open GitHub or GitLab issues should become tasks |
| `/baozi-plane sync` | A task's artifacts should be copied to a Plane work item |
| `/baozi-plane ticket`, `/baozi-plane link`, `/baozi-plane plan` | A Plane ticket should get child issues and links, and each child issue a task with its requirement and plan copied onto it. Each asks once before its first Plane write |
| `/baozi-plane clear` | The user asks to delete a ticket whose issues are all merged and learned, on Plane and here. Never proposed |
| `/baozi-ask why` | The user asks why code is written the way it is |
| `/baozi-learn growth` | The developer wants to see what keeps recurring across their last ten tasks |
| The `baozi-docs` skill | One project document, such as a flow, report, or estimate |
| The `baozi-html-page` skill | A page should open in a browser offline, new or rebuilt from a Markdown file |
| The `baozi-graphify` and `baozi-archify` agents | A knowledge graph or an interactive diagram, when that optional tool is installed |
| `/baozi-verify-features` | The project needs its own verification skill, or the feature map needs checking against the app |
| `/baozi-audit` | Baozi itself should be graded against the case catalog |
| `sh .claude/scripts/skill-usage.sh [project-dir]` | The developer asks which skills get used and which never fire. A hook logs each Skill call to `skill-usage.tsv` in `~/.baozi/` |
| `sh .claude/scripts/flow-time.sh <task-folder>` | The developer asks how many minutes each role spent on a task, summed from the Log in `flow.md` |
| `/baozi-upgrade` | `.claude/` should be upgraded from the developer's Baozi checkout |
| `/baozi-help` | The user asks how Baozi works, what is next, or wants to leave feedback. With no argument it prints the switches, then where the project stands |

## When stuck

Every refusal comes from a script, so no argument gets past it. Read its output in full first: it names the failing check and usually the command that clears it. This table adds what the refusal means for the user and the move to propose.

| Refusal | Printed by | What it means | Next move |
| --- | --- | --- | --- |
| `✗ Blocked: the knowledge base is not ready.` | `kb-status.sh --gate --needs <kb-relative-file>`, from `/baozi-task`, `/baozi-plan`, `/baozi-hotfix`, or `/baozi-plane intake` | A page named by `--needs` is missing, unfilled, or not applicable. Other unfilled required pages only warn | Run the `/baozi-knowledge` command on each blocked line. "There is none" with a reason is an answer |
| `✗ /baozi-plan cannot run.` | `requirement-gate.sh` | The requirement is not Agreed, or does not record the questions asked or the rules checked | `/baozi-task <task-name>` |
| `✗ /baozi-implement cannot run.` | `plan-gate.sh` | No plan, a Draft plan, or an Approved plan with missing required answers, invalid optional answers, or a changed requirement. `Unused code`, `Base`, and build questions may be omitted | `/baozi-plan`, or `/baozi-hotfix` for a Draft hotfix plan. `task-list.sh` names which |
| `✗ /baozi-implement cannot run.` with `Approved by is trusted, but` | `plan-gate.sh` | The plan claims approval without asking, but the project is not at the trusted level or the plan is larger than small | `sh .claude/scripts/autonomy-level.sh .` prints the level and why. Or set the plan back to Draft and run `/baozi-plan` |
| `✗ /baozi-implement cannot run.` with `which plan-gate.sh does not know` | `plan-gate.sh` | The plan's `Approved by` field holds a value other than `trusted`, `continuous`, or `flow`, often a typo or a hand edit | Remove the field when the user approved the plan, or set the plan back to Draft and run `/baozi-plan` |
| `✗ /baozi-implement cannot run.` with `Approved by is continuous, but` | `plan-gate.sh` | The project is not at the continuous level, or no map in `knowledge-base/maps/` links the task with the approval line under `## Decided` | `autonomy-level.sh` prints the level, and `sh .claude/scripts/continuous-approval.sh . <task-name>` what is missing. Or set the plan back to Draft and run `/baozi-plan` |
| `✗ Changes outside the plan's declared scope` | `scope-check.sh` | A non-test file changed that the plan never listed, or two tasks are building | With one task building, `scope-extend.sh` adds the path to the scope and logs it under Scope changes. `/baozi-review` never runs it and reports the path as a 🔴 finding. With two, revert it, log it, and return to `/baozi-plan` |
| `✗ /baozi-handover cannot run.` with test lines | `test-gate.sh`, exit 1 | No passing, current test run | `/baozi-test`. A project with no tests gets a `Waived:` reason from the user |
| `✗ /baozi-handover cannot run.` with `## Live check has no line for it` | `test-gate.sh`, exit 1 | A listed feature was never driven on the running app | `/baozi-test`, or `/baozi-verify-features setup` first when the project has no verification skill |
| `✗ /baozi-handover cannot run.` with open findings | `review-gate.sh`, exit 1 | `review.md` has unticked 🔴 findings | `/baozi-fix-review` |
| `✗ /baozi-handover cannot run.` with `review.md is malformed` | `review-gate.sh`, exit 3 | A finding lacks its domain or `file:line`, or a header is missing | `/baozi-review` again |
| `✗ summary.md is incomplete` | `summary-check.sh` | A summary section is empty, or the test waiver was not copied | The command its `→` line names |
| `✗` lines naming a domain or a Quick limit | `quick-gate.sh`, from `/baozi-quick-change` | The change outgrew the quick lane | Keep it in the working tree and move the task to `fix`, or `hotfix` when urgent |
| `✗ /baozi-learn cannot run.` | `learn-gate.sh` | An existing `summary.md` is incomplete, or no summary and no recorded stopping outcome exist. Without a summary, it accepts a filled `On hold:` reason, **Blocked on**, or both **Where it stopped** and **State** in `resume.md`. **Tried and failed** alone does not count | Follow the printed command to finish the summary or record why work stopped. `/baozi-learn <task-name>` writes a lesson with that outcome and creates no shipping summary |
| `✗ No base ref found.` | `base-ref.sh`, exit 3, also through `diff-scope.sh`, `test-gate.sh`, and `risk-areas.sh` | Baozi cannot tell which commits belong to this branch | Ask which branch the work started from, then `sh .claude/scripts/base-ref.sh --set . <branch>`. `git config --worktree --unset baozi.base` undoes it |
| `✗ Blocked: .claude/ holds N files Baozi did not ship` | `install.sh` or `uninstall.sh` in the Baozi checkout | The project keeps files inside a path Baozi replaces | Copy them out first, or rerun with `--yes` once the loss is acceptable. `uninstall.sh` also refuses while `knowledge-base/` holds hand-written pages |
| `✗ the CI fix is not ready to push.` | `ci-fix-check.sh`, from `baozi-fix-ci.md` | A CI fix log row is empty or wrong, or one commit fixes two causes | Fill the row, or split the commit, then check again |
| A denied Write or Edit naming `.claude/MANIFEST` | `claude-write-guard.sh`, a PreToolUse hook that runs only when the project wires it, as [Wiring the write guard](#wiring-the-write-guard) shows | The edit targets a file Baozi ships. An upgrade keeps the edit, and `edited-diff.sh` prints it | A project fact goes in `knowledge-base/` through `/baozi-knowledge`; a change to Baozi is feedback |
| A denied tool call from `scope-guard`, `guard`, or `stop-gate` | `scope-guard-hook.sh`, `guard-hook.sh`, or `stop-gate-hook.sh` | The message names the hook, the reason, and the line that turns it off, `BAOZI_DISABLED_HOOKS=<hook>` or `BAOZI_DISABLED_GUARDS=<guard>`, or the plan line that adds the path to the scope | Read the message first. `scope-guard` blocks only a session that is a role of the task, and any other session sees one notice. Each block is appended to `hook-blocks.tsv` in `$BAOZI_HOME` |

## Common situations

| Situation | Propose |
| --- | --- |
| New project | `sh install.sh <project>` from the Baozi checkout, then `/baozi-setup-knowledgebase`, `/baozi-knowledge`, and `/baozi-task` |
| Lost track of where things stand | `/baozi-task` with no argument, or `workflow-status.sh`, which the session start hook already ran |
| The user wants fewer approvals | Give them `! cp .claude/templates/autonomy.yml .claude/autonomy.yml` to type, then have them set `level: trusted` in their own editor; never write the file yourself, since the guards refuse it. A trivial or small plan is then approved with its requirement. `autonomy-level.sh` reads guided until `TESTING.md` is filled with a pass condition on every Handover row. For a goal larger than one session, `level: continuous` lets `baozi-conductor` run a `/baozi-roadmap` map after one approval of its Destination, Out of scope, and a task budget. It still stops for a spec change, a 🔴 left after three rounds, a push or an MR, or a spent budget, and never merges |
| A bug is filed in Plane | `/baozi-plane intake` lists the queue; `/baozi-plane intake <identifier>` starts a task. A bug described in chat is `/baozi-hotfix` or `/baozi-task` |
| Urgent bug in production | `/baozi-hotfix`. A fix that needs a design choice goes to `/baozi-task` |
| The requirement changed mid-task | Edit `requirement.md`, or `/baozi-task <task-name>` if it falls back to Draft. `plan-gate.sh` refuses the old plan, `/baozi-plan` versions it, and `/baozi-implement` keeps ticks on unchanged items |
| Why code is written a certain way | `/baozi-ask why <file>:<line>`, or the question itself. When no source states the reason, it says so and offers `/baozi-knowledge` |
| A test fails | `/baozi-debug`, which diagnoses a wrong plan, a real bug, a wrong test, or a flaky test before fixing |
| The reviewer is wrong | `/baozi-fix-review`. A finding refuted from the code is ticked as a false positive that `/baozi-learn` does not count |
| The user keeps a 🟡 or 🟢 as it is | On the user's word, `sh .claude/scripts/review-tick.sh . <task-name> <file:line> accepted "<reason>"`. A `loop-on: yellow` flow stops looping on it. A 🔴 cannot be accepted |
| No tests, or no recorded test command | `/baozi-plan` records `Waived:` with the user's reason, and `/baozi-test` writes a Not applicable report |
| CI is red after a push | Follow `.claude/references/baozi-fix-ci.md`, one cause per commit |
| Upgrading Baozi | `/baozi-upgrade` in the project, which runs `upgrade.sh`, keeps the project's own files and its edits to files Baozi ships, and lists what it kept. From the checkout, `sh install.sh <project>`, or `upgrade-all.sh <workspace>` for many, which refuses a project with edited files and points to `upgrade.sh`. Then `/baozi-setup-knowledgebase` for template changes |
| The stack triggers no risk area | The Review triggers table in `CONVENTIONS.md`, through `/baozi-knowledge conventions` |
| A task must wait | An `On hold: <reason>` line in its `requirement.md`; removing it resumes the task |
| A shipped task gets feedback or a bug | `/baozi-fix-review feedback <task-name>`. A shipped task whose `summary.md` is Draft counts as being built again while its `feedback.md` has an `open` row, so `scope-guard` and `stop-gate` hold the coder to its scope without asking |
| A Merged task must change again | Merged closes a task, and no hook counts it. On the user's word, run `sh .claude/scripts/summary-status.sh . <task-name> --reopen`, which sets `summary.md` back to Draft, then take the feedback as the row above says. Editing the status line of `summary.md` by hand does not reopen it, because the gates read `steps.yml`. The same change by command is `sh .claude/scripts/task-step.sh --set . <task-name> ship Draft` |
| A Baozi hook gets in the way | Name it on the `disabled-hooks` line of the project's `switches.yml`, or in `BAOZI_DISABLED_HOOKS`, a comma list in the `env` block of `.claude/settings.local.json`, which wins when it is not empty. The names are `workflow-status`, `code-map`, `kb-freshness`, `task-dashboard`, `guard`, `scope-guard`, `stop-gate`, `format`, `skill-usage`, and `claude-write-guard`. `claude-write-guard` runs only when the project wires it, as [Wiring the write guard](#wiring-the-write-guard) shows. `disabled-guards` and `BAOZI_DISABLED_GUARDS` turn off one shipped guard rule. `sh .claude/scripts/switches.sh .` lists every switch and where it is set, and `.claude/references/settings.md` describes each key. Put the project's own hooks in `settings.local.json` |
| A step has no file and should not get one | The user writes `<step>.skipped: yes` and `<step>.reason: <why>` in the task's `steps.yml`, copied from `.claude/templates/task-lifecycle/steps.yml`. `task-step.sh` reads it. A skip with no reason does not count, it lets a gate pass only when the step's file is missing, and Baozi never writes one. The `<step>.status` lines in the same file are what the gates read, and only `task-step.sh --set` writes them |
| A task is too big | No file count stops a plan. `/baozi-split-plan <task>` splits it into approved vertical slices |
| The user corrects the agent | Propose the rule in `knowledge-base/`, never in `.claude/` |

## Wiring the write guard

The shipped settings.json does not run `claude-write-guard.sh`. To deny an edit to a path `.claude/MANIFEST` lists, a project adds this hooks block to its own `.claude/settings.local.json`, beside its permissions. An upgrade keeps that file.

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Write|Edit|MultiEdit",
        "hooks": [
          {
            "type": "command",
            "command": "cd \"${CLAUDE_PROJECT_DIR:-.}\" 2>/dev/null || { cat > /dev/null; exit 0; }; sh .claude/scripts/claude-write-guard.sh . || { cat > /dev/null; exit 0; }",
            "timeout": 10
          }
        ]
      }
    ]
  }
}
```

## How to propose

1. Read the state and the command file the question is about, as How you work in `SKILL.md` lists.
2. Name one concrete next command and the reason from that state, such as "`/baozi-test`, because every breakdown item in `progress.md` is ticked".
3. Offer an alternative only when the user has a real choice, and say what each costs.
4. On the user's yes, run the command as the Rules in `SKILL.md` say. The user can type every `/baozi-*` command. The three that Claude never runs each push, set up a project, or replace `.claude/`, and they are `/baozi-open-mr`, `/baozi-setup-knowledgebase`, and `/baozi-upgrade`. The three method skills, `systematic-debugging`, `test-driven-development`, and `verification-before-completion`, stay out of the `/` menu.
5. When Baozi has no answer, say so plainly and offer to record it as feedback. Do not stretch a command to cover it.

A proposal reads like this:

```text
State: 2026-10-07-export-excel is implementing, 2 of 5 breakdown items open.
→ Next: /baozi-implement 2026-10-07-export-excel. The plan is approved and the breakdown is not done.
```
