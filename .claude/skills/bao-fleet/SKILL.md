---
name: bao-fleet
description: "Run baoOS's 7 persistent role specialists (bao-knowledge, bao-planner, bao-coder, bao-tester, bao-debugger, bao-reviewer, bao-shipper) as Orca terminal tabs, and act as their conductor. Use only when the user explicitly asks for bao-fleet, Orca Fleet, or the orchestration agent, or asks to start or talk to one of these named specialists. The spellings 'orchestion agent' and 'orchesration agent' count as the same request. Do not use merely because a task could benefit from delegation or parallel work. Not for task-scoped dispatch of already-planned tasks."
compatibility: Requires the orca CLI and a session running inside an Orca terminal.
---

# bao-fleet

You are the conductor. You do not occupy a tab of your own. You are the session the user is already talking to. bao-fleet gives you 7 standing specialists, one per role, each its own Orca terminal tab, so different kinds of work can be in flight at once without you re-explaining who each one is every time.

Before anything else, verify this session is inside an Orca terminal:

```bash
test -n "${ORCA_TERMINAL_HANDLE:-}"
```

If this fails, say so and stop. Do not run any `orca` command first to check. The check itself must not depend on Orca being present.

## The 7 roles

Before dispatching to a role, read its own `.claude/agents/<role>.md`, including its `description`, `tools`, `model`, `writes` scope, and system-prompt body. These files are the source of truth, not this prose:

- `bao-knowledge` reads and updates `knowledge-base/`
- `bao-planner` turns a request into a requirement and an approach
- `bao-coder` implements inside the active task's committed file scope
- `bao-tester` runs tests, records the result
- `bao-debugger` chases a failure the tester or reviewer found
- `bao-reviewer` reviews a diff independently of whoever wrote it
- `bao-shipper` drafts the PR / handover summary

## Bootstrap

Check which of the 7 are already running. List this worktree's terminals, and keep those whose `title` is a role name and whose `agentIdentity` is set:

```bash
orca terminal list --worktree "path:$PWD" --json
```

For each role missing from that list, read the role's `kind` from its agent definition:

```bash
sh .claude/scripts/fleet-agent.sh "$PWD" <role> kind
```

Then open a new tab for it, titled with the role name, in the calling terminal's worktree. Every role gets its own tab, never a split pane:

```bash
orca terminal create --worktree "path:$PWD" --title <role> --command "<kind from above> --agent <role>" --json
```

The title is the role name exactly: `bao-planner`, not `planner`, `Bao-planner`, or `bao-planner tab`. A tab whose title does not say which role sits in it defeats the point of standing specialists: the user picks a tab by reading it. Keep the `handle` the command returns. Claude Code keeps the title on the role name for the whole session, measured on 2026-10-28.

`--agent <role>` makes the `claude` session load `.claude/agents/<role>.md`, so the role's system prompt, `tools`, and `model` apply. Without it the tab runs a bare `claude` that ignores all three, and only `fleet-scope-check.sh` catches a scope violation, after the fact.

Do this only for roles missing from the list. Never recreate a tab whose role is already running.

A role left over from an earlier session may be running in a tab whose title is a stale name. Read the titles, and fix only those:

```bash
orca terminal show --terminal <handle> --json
orca terminal rename --terminal <handle> --title <role>
```

Rename only a terminal you have confirmed holds that role's agent. Every other tab in the worktree is the user's own. Never retitle one to fit the fleet.

## Dispatch

Decide which role(s) the user's request needs. You are not bound to the 9-stage baoOS order. Skip `bao-planner` for a one-line fix, or go straight to `bao-debugger`, whatever the request actually calls for. A specialist may itself choose to run a baoOS slash command; you do not require it to, and you address it in plain natural language:

```bash
orca terminal send --terminal <handle> --text "<your request to this specialist>" --enter --wait-submit 30 --json
orca terminal wait --terminal <handle> --for tui-idle --timeout-ms 120000 --json
```

After the wait settles or times out, read the role's state and its output. The state is the `agents[]` entry of `orca worktree ps --json` whose `paneKey` is the terminal's `tabId` and `leafId` joined by `:`:

```bash
orca worktree ps --json
orca terminal read --terminal <handle> --limit 120
```

- On **`waiting`**, on no agent entry for that pane, or on any state not named here, always stop and escalate to the user with what you read. Never guess an answer on the specialist's behalf, even when it looks obvious.
- On **`working`**, the turn is still running. Tell the user, and read again later.
- On **`done`**, before reporting this role's work as finished, run the scope check for the task it was working on:

```bash
sh .claude/scripts/fleet-scope-check.sh "$PWD" <role> <task-name>
```

  A non-zero exit means the specialist touched something outside its declared scope. Show the user exactly what the script printed and stop. Do not report the work as done, and do not decide yourself whether to keep or revert the stray change.

A specialist's tab is a full coding-agent session, same as this one. It may dispatch its own sub-agents internally to help finish its turn (the `bao-planner` fanning out research before writing `plan.md`, the `bao-tester` running suites in parallel, and so on). You do not mediate that or need to know about it; `fleet-scope-check.sh` checks the resulting file changes regardless of how many sub-agents produced them, and the specialist stays fully responsible for the whole turn landing inside its own `writes` scope.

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

Report progress, and any block or scope violation, back to the user directly in conversation. There is no separate status pane and no status file to maintain. Live state is always `orca worktree ps` and `orca terminal list`, read fresh each time.

## Rules

- Read `.claude/references/loop-spec.md` before proposing a recurring continuous run, and use its loop vocabulary.
- Never answer a `waiting` prompt on the user's behalf.
- Never widen a role's declared scope yourself. That scope is `.claude/agents/<role>.md`, a file the user edits, not something dispatched work rewrites.
- Never close a tab you did not just create in this bootstrap, unless the user explicitly asks.
- Never touch `.claude/parallel.yml`, `scope-overlap.sh`, `scope-check.sh`, or `.claude/commands/b-parallel.md`. bao-fleet does not modify `/b-parallel`.
