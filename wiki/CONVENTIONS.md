# Conventions

Created: 2026-11-03 · Updated: 2026-12-31

> [!SUMMARY]
> Ruff, mypy, ESLint, and Prettier are configured. The commands that run them are in `operations/commands.md`.

## Where the formatter and linter config lives, and what runs it

Source: `apps/backend/pyproject.toml` for Ruff and mypy, `apps/frontend/eslint.config.mjs` for ESLint, and `apps/frontend/.prettierrc.json` for Prettier.

The `check:` and `auto-fix` lines in `operations/commands.md` run them. `.github/workflows/ci.yml` runs the `check:` line on pull requests and on pushes to main and dev. `.githooks/pre-push` runs it before a push, for a developer who turns the hook on as `operations/setup.md` says.

## How many files one task may change before it must be split

Max files per task: 15

## Which changes the quick lane may take
<!-- kb:optional -->
<!-- Optional. quick-gate.sh already refuses any security, api, or data
     path. These two fields narrow it further. A blank
     field means no limit.
     Quick max lines: added plus removed lines in the whole diff, not counting
     a test file the change adds.
     Quick paths: globs separated by spaces. Every changed path must match one,
     except a test file the change adds.
     Example: Quick max lines: 40
              Quick paths: *.css *.scss src/i18n/* -->

Quick max lines: ____

Quick paths: ____

## What a reviewer rejects that no linter catches

- A new dependency or technology comes with the reason it is needed. Redis is added only when a measured need appears.
- An architecture change has an ADR in `wiki/decisions/`.
- TypeScript uses `any` only with a stated reason.
- Every Python function has type hints.
- A list whose length depends on the data goes to a SQL statement as one array parameter, never one parameter per item. The PostgreSQL client library refuses a statement with more than 65,535 parameters.
- A UI value such as a color, spacing, radius, or breakpoint comes from a design token when one exists. A page may use a literal value otherwise.
- A new component is written only when no shared component does the job, and it never duplicates one.
- A component uses the shared tokens and variants.
- A commit message follows Conventional Commits.
- No secret and no `.env` file is committed.

Source: `docs/engineering-playbook.md`, Steps 2 and 4 and the project-wide rules. The rule on lists in a SQL statement comes from [the root cause report of importer-large-file](tasks/2026-12-25-importer-large-file/root-cause.md)

## Where an internal error becomes a response, and whether its message reaches the user

The GraphQL endpoint turns every error into an entry in `errors`, with its code in `errors[].extensions.code`. A raw exception message never reaches the user. The frontend writes the text the user sees from that code.

The Excel import script runs in a terminal and reports errors there, to the person who ran it. An unavailable database becomes one fixed line without the driver's message, and exit code 3. Any other database error leaves the script as a traceback. `operations/commands.md` lists the exit codes.

## Which fields must never appear in a log line

| Field | What to do instead |
| --- | --- |
| `OPENAI_API_KEY` | Never log it |
| `DATABASE_URL` | Never log it, because it holds the database password |
| `Authorization` header | Redact to `Bearer ***` |

## Which log level pages someone at 3am

None. The project has no on-call, so no log level pages anyone.

## Where migrations live, and which environments they may run in without asking

Source: `apps/backend/alembic/versions/`.

Local runs migrations freely. Production runs them only through the deploy step on Render, never by hand.

## Whether down-migrations are written, and how production recovers without one

No. Production recovers by a forward fix in a new migration, and from Supabase backups.

## Which WCAG level the UI must meet, and what checks it

WCAG 2.2 AA. A manual keyboard pass over the critical flows before each release checks it. No automated tool runs, because the playbook adds no dependency before a need appears.

## Module boundary check
<!-- kb:optional -->
<!-- Optional command that checks imports or module boundaries. The stop gate
     runs it with the lint check after a code edit. Example:
     Module boundary check: npm run check:boundaries -->

Module boundary check: ____

## Review triggers
<!-- kb:optional -->
<!-- Optional. /b-review picks its review domains from the changed paths and
     lines. Each domain has built-in triggers, listed in the registry of review
     domains, and they know common folder names, not every stack. Add a row
     when this project keeps a kind of code where no built-in trigger looks.
     A row adds to the built-ins and never removes one. An empty table means
     the built-ins alone, and this section may stay empty.
     Domain: data, api, security, performance, scripts, accessibility, or
     agent-config. A row naming anything else is ignored.
     Paths: parts of a path, separated by spaces. A changed path that contains
     one selects the domain.
     Content: one extended regular expression, or blank. A changed line that
     matches it selects the domain. Write a pipe inside it as \|.
     Examples, one stack per row:
     | data | db/migrate/ db/schema.rb | |                      (Rails)
     | data | alembic/versions/ | |                             (Alembic)
     | api | .controller.ts | |                                 (NestJS)
     | security | | @(Get\|Post\|Put\|Patch\|Delete)\( |        (NestJS)
     | security | | @(Get\|Post\|Put\|Patch\|Delete)Mapping |   (Spring)
     | security | | http\.ResponseWriter |                       (Go net/http)
     | performance | | httpx\.\|https\.get\(\|\.Do\(req |        (httpx, Node, Go)
     | performance | | findMany\(\|findAll\(\|findBy |            (Prisma, Sequelize, Spring Data)
     | accessibility | .blade.php .cshtml .jsp resources/views/ | | (Laravel, ASP.NET, JSP)
     | scripts | bin/ .bash | |                                 (extensionless and Bash scripts) -->

| Domain | Paths | Content |
| --- | --- | --- |
| data | alembic/versions/ | |
| api | /graphql/ | @strawberry\. |
| security | /graphql/ | @strawberry\. |
| performance | /adapters/ | \.chat\.completions\.\|\.responses\.(create\|parse)\(\|session\.(execute\|scalars?\|get)\( |

## Related

- [Commands](operations/commands.md)
- [Testing](TESTING.md)
