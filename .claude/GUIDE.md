# Baozi user guide

> [!SUCCESS] Approved
> Created `2026-11-13` · Updated `2026-11-13`

Baozi is for a developer who works from written requests, such as a client's ask or a ticket. Each change leaves a requirement, a plan, a test result, and a review in the repository, so a teammate can pick the work up in another session. It is one author's workflow, installed unchanged into many projects.

It leaves some work out on purpose. It never merges a pull request, never sets its own autonomy level, never writes a project fact for you, and never marks a step as skipped.

> [!SUMMARY]
> Baozi turns a request into a requirement, a plan, a tested change, and a review, and keeps each as a file in the repo. Type the commands in Claude Code. The whole guide is `.claude/GUIDE.md`.
>
> - **Getting started.** Run `/baozi-onboard` once, then `/baozi-knowledge`. Start a new session after an install or an upgrade.
> - **Doing a task.** `/baozi-task`, `/baozi-plan`, `/baozi-implement`, then test, review, and ship. Each reply ends with a `→ Next:` line naming the command to type.
> - **A quick fix.** `/baozi-quick` for a small text, style, or position change, `/baozi-hotfix` for an urgent bug.
> - **When something blocks you.** Read the message. It names the hook, the reason, and the line that turns it off.
> - **What to turn off and where.** `sh .claude/scripts/switches.sh .` lists every switch, and the project's `switches.yml` changes them.
> - **Anything else.** Ask `/baozi-help "<question>"`.

## Getting started

Baozi is already in the project when you read this. Whoever set the project up ran `sh install.sh <project>` from the Baozi checkout.

1. Open the project in Claude Code in a new session. A session loads its commands, agents, and settings when it starts.
2. Type `/baozi-onboard`. It creates the empty `knowledge-base/` folder with its seven required files, asks where HTML pages go, and offers to let the project's test and build commands run without a prompt. It also writes the project's `switches.yml`. Claude never runs this command for you.
3. Type `/baozi-knowledge`. It reads the code and fills the knowledge base, and it asks you only what the code cannot say. The pages hold your project's facts, so the answers are yours.
4. Type `/baozi-help` whenever you are unsure. With no question it shows the guide summary, the switches, where the project stands, and the next command.

To check the setup, run `sh .claude/scripts/kb-status.sh . --gate`. It prints a `Progress: x/y required files.` line.

To bring Baozi up to date later, type `/baozi-upgrade`. It shows what changed and asks before it installs. It keeps your own files and any edit you made to a file Baozi ships. Then run `/baozi-onboard` again so existing pages follow the new templates.

## Doing a task

A task is one request. Its records live in `knowledge-base/tasks/<date>-<slug>/`, one file per step, and the files that exist tell Baozi which step is next. `/baozi-task` with no argument lists every task and the command that comes next.

| Step | Command | What happens | File |
| --- | --- | --- | --- |
| 1 | `/baozi-task "<request>"` | Claude asks questions and drafts the requirement. A bare `yes` approves both. | `requirement.md` |
| 2 | `/baozi-plan` | Claude proposes the approach and the files the change may touch. You approve it. | `plan.md` |
| 3 | `/baozi-implement` | Claude builds the plan item by item, test first, inside those files. | `progress.md` |
| 4 | `/baozi-test` | Claude runs the project's test command and records the result. | `test-report.md` |
| 5 | `/baozi-review` | A separate context reviews the diff and rates each finding 🔴, 🟡, or 🟢. | `review.md` |
| 6 | `/baozi-ship` | Claude checks the gates and writes the pull request text. | `summary.md` |
| 7 | `/baozi-publish` | Claude commits, pushes, and opens the merge request. | none |
| 8 | `/baozi-learn` | Claude writes the lesson from the outcome into your own growth ledger. | none |

Every question Claude asks shows a recommended answer, and replying `yes` accepts it. Each command ends with a `→ Next:` line naming the command to type. You can type it, reply yes, or ask for the work in your own words.

You type `/baozi-publish` yourself, as you type `/baozi-onboard` and `/baozi-upgrade`. Claude never runs these three, because each pushes, sets up a project, or replaces `.claude/`. The push raises a permission prompt that you answer, in every permission mode, `auto` included, while `settings.local.json` keeps `Bash(git push *)` under `ask`, as the install seeds it. A project that moved the rule to `allow` gets no prompt.

Use `/clear` between steps. Each command reads its input from the task folder, the knowledge base, and the code, so it never needs the previous chat.

After a review, an open 🔴 finding sends the work back to `/baozi-implement-review-fix`, and a new review follows. After the third round you decide.

To hand over a whole task, tell `/baozi-help` what you want, such as "fix the login redirect". The conductor picks the branch, the preset, and the dispatch, logs each choice in the task's `flow.md`, tells you, and runs the steps through role agents.

It stops for the requirement, the plan, a push, a merge request, a security finding, the third failed fix round, and a failed scope check.

| Situation | Type |
| --- | --- |
| A test fails | `/baozi-implement-debug`, which finds out whether the plan, the code, or the test is wrong |
| Reviewers comment on the merge request | `/baozi-implement-review-fix feedback <task-name>` |
| The request is too big for one task | `/baozi-tickets` splits a plan, and `/baozi-map` maps work larger than one session |
| You must stop and continue in another session | `/baozi-pause`, then `/baozi-pause resume` |
| A bug is filed in Plane | `/baozi-plane intake` |
| You want to know why code is written a certain way | `/baozi-ask why <file>:<line>` |

## A quick fix

### A small change

`/baozi-quick "<change>"` fits a text, style, or position change in a few lines. It does not fit a change to logic, an API, data, or what a test expects.

Claude names the files and a short slug, and you say yes once. It makes the change, and `quick-gate.sh` checks the size and the review domains. A test or a before and after screenshot proves the change, a separate reviewer reads the diff, and one commit follows. You answer the permission prompt for the push, unless your project allows the push.

When the change grows, the gate refuses and leaves the edit in your working tree. The work then goes to `/baozi-task`, or to `/baozi-hotfix` when it is urgent.

By default the gate also refuses a change that touches the security, api, or data domains. The `max-files` and `sensitive-domains` keys in `switches.yml` change that.

### An urgent bug

`/baozi-hotfix "<what is broken>"` asks three questions: the symptom, the steps to reproduce it, and how to roll the fix back. It writes the requirement and the plan together for one yes. The usual steps from implement to ship follow, each with its gate. A fix that needs a design choice goes to `/baozi-task`.

## When something blocks you

Every block comes from a script or a hook, and its message says why. Read it to the end. It names the check that failed and the command that clears it.

| What you see | What it means | What to do |
| --- | --- | --- |
| Blocked: the knowledge base is not ready | A page the command needs is empty | Run `/baozi-knowledge` on each line listed |
| /baozi-plan cannot run | The requirement is not Agreed | `/baozi-task <task-name>` |
| /baozi-implement cannot run | The plan is missing or still a draft | `/baozi-plan` |
| Changes outside the plan's declared scope | A file changed that the plan never listed | Revert it, or add it in `/baozi-plan` |
| scope-guard blocked this write | The same, caught before the write | Add the path to the plan's scope list, as the message says |
| /baozi-ship cannot run, with test lines | There is no passing test run | `/baozi-test` |
| /baozi-ship cannot run, with open findings | `review.md` has an open 🔴 finding | `/baozi-implement-review-fix` |
| guard-hook blocked this call | The command discards work, such as `rm -rf` or a force push | Run it yourself with `! <command>` if you mean it |
| stop-gate blocked this stop | The coder stopped with plan items unticked | Finish each item, or report what blocks it |

A session that is not working on the open task is not blocked. It sees one notice line and the write goes through.

Each block message names its hook, the reason, and the line that turns it off, either `BAOZI_DISABLED_HOOKS=<hook>` or `BAOZI_DISABLED_GUARDS=<guard>`. A scope block names the plan line that adds the path instead.

Each block is also appended to `hook-blocks.tsv` in `$BAOZI_HOME`, by default `~/.baozi/`, so you can see which hook blocks most.

Each task folder holds `steps.yml`, which records the status of every step. To skip a step, set `test.skipped: yes` and `test.reason: <why>` for it there, or copy `.claude/templates/task-lifecycle/steps.yml` into an older task folder first. You write the skip lines, and Baozi never does. The `<step>.status` lines are Baozi's: `task-step.sh --set` writes them together with the status line of the step's document.

A skip with no reason does not count. A skip lets a gate pass only when that step's file is missing, and it never overrides a draft plan or a failing test report.

To park a task, add an `On hold: <reason>` line to its `requirement.md`, and remove the line to resume. To continue it in another session, use `/baozi-pause`.

## What to turn off and where

`sh .claude/scripts/switches.sh .` prints every switch, its value, and where the value came from, which is the default, the file, or the environment. `/baozi-help` prints the same table.

The project's `.claude/switches.yml` holds the switches, with one line of explanation above each. `/baozi-onboard` creates it, and an upgrade keeps it. A non-empty environment variable wins over the file. Set one in the `env` block of `.claude/settings.local.json`.

| Hook | What it does |
| --- | --- |
| `workflow-status` | Prints where each task stands when a session starts and when you type a `/baozi-` command |
| `code-map` | Adds a short map of the code at session start, sized by `BAOZI_CODE_MAP_CHARS`, 2000 by default |
| `kb-freshness` | After you edit a knowledge-base page, warns about pages that cite it and were not updated today |
| `task-dashboard` | Rewrites the task list page under `knowledge-base/tasks/` after a write |
| `guard` | Blocks or warns on risky commands, using the rules in `.claude/guards/` |
| `scope-guard` | Stops a task's roles from writing a file outside the plan's scope |
| `stop-gate` | Stops the coder from finishing while plan items are unticked or files stray outside the scope |
| `format` | Runs the project's format-one-file command after an edit |
| `skill-usage` | Logs each skill call to `skill-usage.tsv` in `$BAOZI_HOME` |
| `claude-write-guard` | Denies a write to a file an upgrade replaces. The shipped `settings.json` does not wire it |

To turn a hook off, add its name to the `disabled-hooks` line of `switches.yml`, as in `disabled-hooks: stop-gate, format`.

The `disabled-guards` line does the same for one rule in `.claude/guards/`, named by its file without `.md`.

The same file sets how the conductor runs tasks and the limits of the quick lane, with one explanation line above each key.

How much Baozi may approve without asking is the `level` in `.claude/autonomy.yml`, either guided, trusted, or continuous. Only you set it.

Type `! cp .claude/templates/autonomy.yml .claude/autonomy.yml`, then edit `level:` in your own editor.

The `trusted` level needs a filled `knowledge-base/TESTING.md`. Without it the level reads as guided.

An upgrade keeps a file you edited under `.claude/`, installs the rest, and lists what it kept. `sh .claude/scripts/edited-diff.sh .` prints each edit against the copy it started from, so you can carry it back to the Baozi repository. A kept file does not receive Baozi's later changes to it, and `edited-diff.sh . --upstream` prints what those changes are.

Put your own permissions and hooks in `.claude/settings.local.json`, and your own commands, skills, and agents in files of their own.

## Related

- [Rules Claude follows in this project](CLAUDE.md)
- [The order of the commands](workflow.yml)
- [The switches template](templates/switches.yml)
- [Claude's own guide, read through `/baozi-help`](skills/baozi-assistant/guide.md)
