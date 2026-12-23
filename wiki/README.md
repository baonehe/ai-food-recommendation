# Wiki

Built with Baozi 11.32.1.

Fill top to bottom. `/baozi-task`, `/baozi-plan` and `/baozi-build` stay blocked
until every item under **Required** is ticked.

`[-]` marks a section this project does not have.

## Required

- [x] ARCHITECTURE.md
- [x] CONVENTIONS.md
- [x] SCOPE.md
- [x] TESTING.md
- [ ] WORKFLOW.md
- [x] operations/commands.md
- [x] operations/setup.md

## First week

- [ ] api/common/authentication.md
- [ ] api/common/authorization.md
- [ ] api/common/conventions.md
- [ ] api/common/error-codes.md

## When you touch it

- [ ] DECLINED.md
- [x] GLOSSARY.md
- [ ] operations/observability.md
- [ ] operations/test-accounts.md

## Writing rules

- Record what the code cannot tell you. For what it can, write a
  `Source:` line pointing at the file instead of copying it.
- Client documentation is linked, never copied.
- `tasks/` is a work log. Never cite it as knowledge.
- Pages outside **Required** are created the first time
  `/baozi-wiki <section>` opens them. No database, no HTTP API, no
  Docker? Mark that section not applicable there instead.
- Update through `/baozi-wiki <section>`, not by hand, so this
  dashboard stays accurate.
