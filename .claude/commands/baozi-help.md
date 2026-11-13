---
name: baozi-help
description: Explain how to use Baozi, propose the next step from the project's state, or record feedback about Baozi
argument-hint: "[question | feedback | report]"
---

# /baozi-help [question | feedback | report]

Hands the request to the `baozi-conductor` agent, which reads the project's real state and answers as a guide. It proposes the next command with its reason.

## Steps

1. Read the argument:
   - none: show the guide summary and the switches, summarise where the project stands, and propose the next step
   - `feedback`: record feedback about Baozi for its maintainer
   - `report`: list the feedback work items in Plane
   - anything else: a question about Baozi
2. With no argument, run `sh .claude/scripts/help-summary.sh` and print its output as it is. It is the summary of `.claude/GUIDE.md`, the user guide, which holds the whole page. When the script exits non-zero, print its message and go on.
3. With no argument, run `sh .claude/scripts/switches.sh .` and print every row as a table of Switch, Value, Source, and Note. Say in one line how many switches are off or set by a file or the environment. A row that reads on and default is Baozi with nothing changed. The project's `switches.yml`, which `/baozi-onboard` creates, changes them.
4. Dispatch the `baozi-conductor` agent (Agent tool) with the request exactly as given, followed by this line: `You run as a subagent of this session, so record no tab for baozi-conductor.` When this session is already `baozi-conductor`, follow `.claude/skills/baozi-assistant/SKILL.md` yourself. When the conductor has an open tab, give it the request there, as The conductor's tab in `.claude/references/role-tab.md` says, and skip steps 5 and 6.
5. Relay the agent's answer without changing its proposal. If it stopped because the assistant guide is missing, say so and stop. When the answer ends with `Critique needed: <task>`, run the plan critique yourself without asking: follow step 9 of `.claude/skills/baozi-plan/SKILL.md` for that task, dispatch the fresh `baozi-reviewer` through the Agent tool, then send the reviewer's questions to the agent as step 6 says and relay its next answer.
6. Send a follow-up in the same session to the agent dispatched in step 4.

## Rules

- Run a proposed command the way the Rules section of `.claude/skills/baozi-assistant/SKILL.md` says.
- Never write inside the project or `.claude/`. A feedback entry goes to Plane as one work item, from what `.claude/scripts/feedback-item.sh` printed, and only after the user has seen it.

## Output shape

    Getting started. Run /baozi-onboard once, then /baozi-knowledge.
    Doing a task. /baozi-task, /baozi-plan, /baozi-implement, then test, review, and ship.
    ...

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
