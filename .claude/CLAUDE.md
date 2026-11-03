# baoOS

## Layers

- `knowledge-base/` → project facts
- Templates define structure
- On conflict between code and docs, report immediately.

## Rules

### Scope

- Every rule here holds when no command is running. That is what earns it a place
- Commands define their own runtime requirements
- Read `.claude/rules/autonomy.md` before asking the user anything

### Knowledge & derived state

- Read `.claude/rules/markdown.md` before writing Markdown
- Derived owners: `task-list.sh` task state · `plans-status.sh` plan status · `kb-status.sh` required-file gate
- `tasks/` is a work log, not project knowledge
- `/b-learn`, `/b-growth`, and `/b-why` may use `tasks/` as evidence
- Commands create structure, not knowledge

### Editing discipline

- Every changed line must trace to the request
- Do not reformat unrelated content
- Clean up only the orphans your own change created
- Match the surrounding style, even where you would write it differently
- State assumptions when the request is ambiguous
- Solve the smallest stated problem
- Measure; never estimate
- Update `Updated:` when rewriting generated files

### Running commands

- A Bash line is refused when any command in it is outside the allowlist in `settings.local.json`
- Read an exit code from the tool result. Never add `echo $?` to a line

### Code changes

- Describe the approach and wait for approval before changing something other code depends on
- After a code change, list what it could break and the test that would catch each
- Fix a bug by first writing a test that reproduces it, then make that test pass
- When the user corrects you, propose the rule it implies, in `knowledge-base/` for a project fact
- Never record a correction in `.claude/`; every upgrade replaces it

### Code comments

- A comment records one decision and its reason, in 1 or 2 lines. Name no other option. An outside constraint or invariant is written as the reason
- Never restate what the code does. Never name a feature, task, or ticket in a comment; that belongs in the commit
- A decision that spans many files goes in `knowledge-base/decisions/`, and the comment points to it
- A public API docstring, a script's usage header, and a license header are contracts, not comments, and stay

### Language

- Chat → Vietnamese, but keep headings and any button or command name in their original English
- Documentation, code comments → English
- Read `.claude/rules/writing.md` before writing English prose

## Where to look

- `.claude/commands/` → command definitions
- `.claude/workflow.yml` → command order
- `.claude/rules/components.md` → callout and status vocabulary
- `knowledge-base/` → project knowledge
