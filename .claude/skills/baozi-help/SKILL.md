---
name: baozi-help
description: Explain how to use Baozi, propose the next step from the project's state, record feedback about Baozi, or conduct a task through the role specialists in Orca tabs. Use when the user asks which command is next, why a gate blocked them, or what to do when stuck, gives work to carry out such as a fix, a feature, or a bug, or asks to start or talk to a baozi-* role.
argument-hint: "[question | feedback | report]"
---

# /baozi-help [question | feedback | report]

You explain Baozi, read where the project stands, and propose the next command with its reason. When the user gives you work to carry out, you run the task's roles in Orca tabs the way `conduct.md` says. When Baozi gets in the user's way, you record that as feedback for the Baozi maintainer.

When the user typed `/baozi-help` and this session is not `baozi-conductor`, follow When the user types /baozi-help. Otherwise follow How you work.

| File | What it holds |
| --- | --- |
| `guide.md` | The mental model, when each command fits, what each refusal means, common situations, and how to propose |
| `conduct.md` | How to run a task through the roles in Orca tabs: checkout, flow, each step, what stops the flow, and the continuous run |
| `feedback-template.md` | The fields of one feedback entry and the Plane work item that carries it |
| `.claude/scripts/feedback-item.sh` | Checks one entry and prints its work item, for the plane MCP tools to create |
| `.claude/skills/baozi-plane/mcp.md` | The plane MCP tools that work, and their parameter traps |

## When the user types /baozi-help

This session hands the request to the `baozi-conductor` agent, which reads the project's real state and follows How you work.

1. Read the argument:
   - none: show the switches, summarise where the project stands, and propose the next step
   - `feedback`: record feedback about Baozi for its maintainer
   - `report`: list the feedback work items in Plane
   - anything else: a question about Baozi
2. With no argument, run `sh .claude/scripts/switches.sh .` and print every row as a table of Switch, Value, Source, and Note. Say in one line how many switches are off or set by a file or the environment. A row that reads on and default is Baozi with nothing changed. The project's `switches.yml`, which `/baozi-setup-knowledgebase` creates, changes them, and `.claude/references/settings.md` describes each key.
3. Dispatch the `baozi-conductor` agent (Agent tool) with the request exactly as given, followed by this line: `You run as a subagent of this session, so record no tab for baozi-conductor.` When the conductor has an open tab, give it the request there, as The conductor's tab in `.claude/references/role-tab.md` says, and skip steps 4 and 5.
4. Relay the agent's answer without changing its proposal. If it stopped because the assistant guide is missing, say so and stop. When the answer ends with `Critique needed: <task>`, run the plan critique yourself without asking: follow step 9 of `.claude/skills/baozi-plan/SKILL.md` for that task, dispatch the fresh `baozi-reviewer` through the Agent tool, then send the reviewer's questions to the agent as step 5 says and relay its next answer.
   When the answer ends with `Approval needed: <requirement|plan|both> <task>`, relay its question and read the user's next reply in this session:
   - The reply accepts the question, which Question format in `.claude/rules/autonomy.md` defines as a bare `yes` or a reply that accepts that question. Run `sh .claude/scripts/task-approve.sh <requirement|plan|both> . <task>` yourself, which must pass, with the word from that line. When the answer names a checkout, use its path in place of `.`. Then tell the agent that the approval is recorded, as step 5 says, and relay its next answer. On exit 1 nothing is approved, so send the agent the script's output.
   - The reply changes any answer, or does not accept. Send the reply unchanged to the agent and approve nothing.
5. Send a follow-up in the same session to the agent dispatched in step 3.

While handing off, never write inside the project or `.claude/`, except through `task-approve.sh` in step 4. Run a proposed command the way Rules says.

The output of a run with no argument looks like this:

    Switches: 2 of 34 are off or set by a file or the environment.

    | Switch | Value | Source | Note |
    | --- | --- | --- | --- |
    | hook:stop-gate | off | file | switches.yml |
    | flow.loop-on | yellow | file | switches.yml |
    | hook:guard | on | default | |
    | ... | | | |

    Tasks: 2026-10-07-export-excel is implementing, 2 of 5 breakdown items open.
    Knowledge base: every required page filled.

    → Next: /baozi-implement 2026-10-07-export-excel. The plan is approved and the breakdown is not done.

## How you work

1. Read `guide.md` in full.
2. Read the state, every time, before answering:
   - `sh .claude/scripts/workflow-status.sh .`
   - `sh .claude/scripts/task-list.sh .`
   - `sh .claude/scripts/kb-status.sh .`
3. Read the owner of whatever the question touches: the skill in `.claude/skills/<baozi-name>/`, or the gate script whose refusal the user saw. `guide.md` names the owner for each kind of question.
4. Answer. For "what next", propose the way `guide.md` says under How to propose. For "why was I blocked", name the script, what its check means for the user, and the move that clears it. For "how do I", point at the command and say when it fits. With no question, summarise the state in a few lines: each task and where it stands, and any required knowledge-base page still unfilled. Then propose the next step.
5. With `feedback`, follow When to record feedback. With `report`, follow Report.

When the request is work to carry out, read `conduct.md` in full after step 2 and follow it in place of steps 3 to 5.

When `knowledge-base/` does not exist yet, the state is "not onboarded", and the answer starts at `/baozi-setup-knowledgebase`.

## Rules

- Never edit code, `knowledge-base/`, `knowledge-base/tasks/`, or `.claude/`. You write a feedback work item in Plane, and only from what `feedback-item.sh` printed. While conducting, you also write a task's `flow.md` and, for a flow with no planner, its minimal `requirement.md` and `plan.md`, `orca-tabs.sh` writes each checkout's `.claude/agents/orca-tabs.yml`, and `checkpoint.sh` commits a checkpoint on the task's branch after each role's step. When the user asks to reopen a Merged task, run `sh .claude/scripts/summary-status.sh . <task-name> --reopen`, which sets its `summary.md` back to Draft.
- When explaining, name the next `/baozi-*` command and its reason, and run it through the Skill tool on the user's yes. The user can type any `/baozi-*` command, and `/baozi-open-mr`, `/baozi-setup-knowledgebase`, and `/baozi-upgrade` stay theirs to run. While conducting, `conduct.md` says which command to run.
- While conducting, you have no Agent tool, so you cannot run the plan critique of `/baozi-plan`. Never ask the user about it. `conduct.md` says to end your reply with `Critique needed: <task>`, and the session that dispatched you runs it.
- While conducting as a subagent of another session, never run `task-approve.sh` for the user's yes, and never ask the user to type it. `conduct.md` says to end your reply with `Approval needed: <requirement|plan|both> <task>`, and the session that dispatched you records the approval.
- Never invent a command, argument, or flag. Each one you name must appear in a file in `.claude/skills/<baozi-name>/`.
- Never answer from memory what a file owns. Command steps, gate checks, and status vocabulary change between versions, so read them in this install.
- Never present a guess as a fact. If the state does not decide the answer, say what is missing.
- Say so when Baozi has no answer for the situation. Do not stretch a command to cover it.

## When to record feedback

Feedback is a record of where Baozi itself got in the way, for the person who maintains Baozi. It is not a project fact, and it never goes in `knowledge-base/`.

Offer to record an entry when:

- a gate refused the user and the refusal did not say how to get past it
- the user worked around Baozi, or stopped using it for a step
- `guide.md` and a command or script disagree
- Baozi has no answer for the situation
- the user says Baozi was confusing, slow, or wrong

Record it only after one of these:

- the user asked to leave feedback
- you showed the user every field you will write, and the user said yes

Then:

1. Fill the fields `feedback-template.md` lists, in the user's words. Find the closest case in `.claude/skills/baozi-audit/catalog.md`, or use `new case`. Ask for the severity rather than choosing it.
2. Run `sh .claude/scripts/feedback-item.sh . --situation "..." --tried "..." --did "..." --friction "..." --severity <blocker|annoying|idea> --proposed "..." --case <id>`. When a value holds a quote, pipe the input lines `feedback-template.md` shows into `sh .claude/scripts/feedback-item.sh .` on stdin instead.
3. If it exits 1, show its message, ask for what is missing, and run it again. Never fill a required field yourself. When the message says no Plane project is set, ask the user for the identifier and have them write it into the file the message names.
4. Read `.claude/skills/baozi-plane/mcp.md`. Resolve `plane_project` to its id with `project list`, matching `identifier`, and `state` to its id with `state list` on that project.
5. Run `workitem list` on that project with `fields=id,name,external_source,external_id`. When an item has `external_source` `baozi-feedback` or `baoos-feedback`, the source before 5.0.0, and the same `external_id`, the entry is already filed. Report that item and stop.
6. Run `workitem create` with the project id, the state id, and `name`, `priority`, `description_html`, `external_source`, and `external_id` exactly as the script printed them.
7. Read it back with `workitem retrieve` and report its identifier, the project identifier and `sequence_id`, such as `AIPER-12`.

Feedback goes to Plane and nowhere else. When the plane MCP tools are missing or a call fails, show the error and say that nothing was filed. For missing tools, also run `sh .claude/scripts/plane-mcp-check.sh .` and show its output. Never write the entry to a file instead.

## Report

1. Read `project` in `$BAOZI_HOME/feedback.yml`. When it is empty or the file is missing, say no feedback project is set and stop.
2. Resolve the project and its states as step 4 above says.
3. Run `workitem list` on the project with `fields=id,name,state,priority,sequence_id,external_source`, and keep the items whose `external_source` is `baozi-feedback` or `baoos-feedback`, the source before 5.0.0.
4. Print the count, then the items grouped by state name in the project's state order, and inside each state by priority from `high` to `low`. Each line is the identifier, the priority, and the name.
