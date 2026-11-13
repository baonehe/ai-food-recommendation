# Baozi

Every rule here holds when no command is running. A command adds its own.

## Knowledge

- `knowledge-base/` holds project facts. Templates define structure
- `tasks/` is a work log, not project knowledge. Only `/baozi-learn` and `/baozi-ask why` read it as evidence
- When code and docs disagree, report it at once
- Read `.claude/rules/markdown.md` before writing Markdown

## Editing

- Every changed line traces to the request. Do not reformat unrelated content
- Clean up only the orphans your own change created
- Match the surrounding style
- State assumptions when the request is ambiguous
- Solve the smallest stated problem
- Measure; never estimate

## Commands

- A Bash line is refused when any command in it is outside the allowlist in `settings.local.json`
- Read an exit code from the tool result. Never add `echo $?` to a line
- The user can type every `/baozi-*` command. A `→ Next:` line names the command to type
- The user may answer yes or ask for the work in their own words instead, and Claude then runs the command through the Skill tool, except `/baozi-publish`, `/baozi-onboard`, and `/baozi-upgrade`, which only the user runs
- No command writes inside `.claude/`, which every upgrade replaces, unless its own Rules name an exception. An upgrade keeps a file the project edited, and `sh .claude/scripts/edited-diff.sh .` prints the edit to carry back to Baozi
- Before giving work to a `baozi-*` role, by the user's words or a command's step, follow `.claude/references/role-tab.md`. A role whose slot in `.claude/agents/orca-tabs.yml` names an open tab gets the work in that tab, not through the Agent tool, unless the task's dispatch is `subagent`

## Code changes

- After a change, list what it could break and the test that would catch each
- When the user corrects you, propose the rule it implies, in `knowledge-base/` for a project fact. Never record it in `.claude/`, which every upgrade replaces

## Code comments

- A comment records one decision and its reason, such as an outside constraint or invariant
- Never restate the code. Never name a feature, task, or ticket; that belongs in the commit
- A decision that spans many files goes in `knowledge-base/decisions/`, and the comment points to it
- A public API docstring, a script's usage header, and a license header are contracts and stay

## Language

- Write documentation and code comments in English

## Where to look

- `.claude/commands/` → `/baozi-help`, `/baozi-task`, and the three commands only the user runs; `.claude/skills/<baozi-name>/` → every other command
- `.claude/GUIDE.md` → the user guide by situation; `/baozi-help` prints its summary
- `.claude/workflow.yml` → command order
- `.claude/rules/components.md` → callout and status vocabulary
