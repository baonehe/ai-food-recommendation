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
- `baozi <script> <args>` runs a Baozi script. `${CLAUDE_PLUGIN_ROOT}` left unexpanded in a Baozi file is the Baozi plugin folder, and `baozi path <rest>` prints its absolute path, such as `baozi path references/role-tab.md`
- Read an exit code from the tool result. Never add `echo $?` to a line
- The user can type every `/baozi-*` command. A `→ Next:` line names the command to type
- The user may answer yes or ask for the work in their own words instead, and Claude then runs the command through the Skill tool, except `/baozi-open-mr`, `/baozi-setup-knowledgebase`, and `/baozi-upgrade`, which only the user runs
- No command writes inside `.claude/` unless its own Rules name an exception. `/baozi-upgrade` replaces the copies of Baozi files there, which `.claude/.baozi-files` lists, and refuses to replace one the project edited
- Before giving work to a `baozi-*` role, by the user's words or a command's step, follow `${CLAUDE_PLUGIN_ROOT}/references/role-tab.md`. A role whose slot in `.claude/agents/orca-tabs.yml` names an open tab gets the work in that tab, not through the Agent tool, unless the task's dispatch is `subagent`

## Code changes

- After a change, list what it could break and the test that would catch each
- When the user corrects you, propose the rule it implies, in `knowledge-base/` for a project fact. Never record it in `.claude/`, where `/baozi-upgrade` replaces the Baozi copies

## Code comments

- A comment records one decision and its reason, such as an outside constraint or invariant
- Never restate the code. Never name a feature, task, or ticket; that belongs in the commit
- A decision that spans many files goes in `knowledge-base/decisions/`, and the comment points to it
- A public API docstring, a script's usage header, and a license header are contracts and stay

## Language

- Write documentation and code comments in English

## Where to look

- `${CLAUDE_PLUGIN_ROOT}/skills/<baozi-name>/` → every `/baozi-*` command
- `${CLAUDE_PLUGIN_ROOT}/references/settings.md` → every key of every yaml file Baozi ships, with its default and effect. Read it instead of expecting a comment in the yaml
- `${CLAUDE_PLUGIN_ROOT}/workflow.yml` → command order
- `.claude/rules/components.md` → callout and status vocabulary
