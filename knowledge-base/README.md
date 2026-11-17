# Knowledge Base

Built with Baozi 5.1.0.

Fill top to bottom. `/baozi-task`, `/baozi-plan` and `/baozi-implement` stay blocked
until every item under **Required** is ticked.

`[-]` marks a section this project does not have.

## Required

- [x] ARCHITECTURE.md
- [x] CONVENTIONS.md
- [x] operations/commands.md
- [x] operations/setup.md
- [x] SCOPE.md
- [x] TESTING.md
- [ ] WORKFLOW.md

## First week

- [ ] api/common/authentication.md
- [ ] api/common/authorization.md
- [ ] api/common/conventions.md
- [ ] api/common/error-codes.md

## When you touch it

- [ ] DECLINED.md
- [x] GLOSSARY.md

## Writing rules

- Record what the code cannot tell you. For what it can, write a
  `Source:` line pointing at the file instead of copying it.
- Client documentation is linked, never copied.
- `tasks/` is a work log. Never cite it as knowledge.
- Pages outside **Required** are created the first time
  `/baozi-knowledge <section>` opens them. No database, no HTTP API, no
  Docker? Mark that section not applicable there instead.
- Update through `/baozi-knowledge <section>`, not by hand, so this
  dashboard stays accurate.
