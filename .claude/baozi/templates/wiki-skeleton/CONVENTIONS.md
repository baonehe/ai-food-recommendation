---
tier: required
retired:
  - old: "## How many files one task may change before it must be split"
---
# Conventions

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Where the formatter and linter config lives, and what runs it
<!-- The rules stay in those files; a copy here is out of date the day someone
     tunes one. Then name the gate, whether a hook, a CI job, or nothing, because a
     check that runs nowhere lets unformatted code land.
     Example: Source: `.prettierrc` · `.eslintrc.cjs`, enforced in CI only -->

Source: ____

## Which changes the quick lane may take
<!-- kb:optional -->
<!-- Optional. quick-gate.sh already refuses any security or data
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
<!-- The real content of this file: a rule with no tool behind it. Naming
     belongs here when a tool does not enforce it: get vs fetch for a read
     that hits the network, the boolean prefix, which DTO names an external
     contract matches on.
     Example: `fetch*` always means a network call; `get*` never does -->

## Where an internal error becomes a response, and whether its message reaches the user
<!-- Name the one boundary that turns every error into a response, and any
     path that has none. A background job with no equivalent loses errors
     silently. Then say whether a raw message ever passes through, and who
     writes the text the user sees instead. -->

## Which fields must never appear in a log line
<!-- The actual field names, not "PII". A reader can grep for `cardNumber`,
     not for a category. Getting this wrong is a leak, not a style problem.
     Example: `password` | never, even hashed
              `authorization` header | redact to `Bearer ***` -->

| Field | What to do instead |
| --- | --- |

## Which log level pages someone at 3am
<!-- The alerting rule per level, not the label. Otherwise on-call is paged
     for a warning that recovers by itself, or sleeps through an error. -->

## Where migrations live, and which environments they may run in without asking
<!-- Only if the project has a database. Otherwise write `None.` here and
     below. The folder, then the rule: someone runs the dev command against
     prod because nothing said not to.
     Example: Source: `db/migrations/`, dev and CI freely; staging and prod
              need a release ticket -->

Source: ____

## Whether down-migrations are written, and how production recovers without one
<!-- A yes or no, not "when needed". If no: restore from backup, forward-fix,
     point-in-time recovery, decided now, not live during the incident.
     Example: no; forward-fix only, and the last full backup is at most 24h old -->

## Which WCAG level the UI must meet, and what checks it
<!-- Only if the project has a user interface. Otherwise write `None.` here.
     Name a version and a level, such as 2.2 AA. A word like "accessible"
     gives /baozi-review nothing to block on. Then name the check that runs it,
     whether a linter rule, an axe run in CI, or a manual pass before a
     release. A level that nothing checks lets a failing change land.
     Example: WCAG 2.2 AA; `eslint-plugin-jsx-a11y` in CI, a manual
              keyboard pass on checkout before each release -->

## Module boundary check
<!-- kb:optional -->
<!-- Optional command that checks imports or module boundaries. The stop gate
     runs it with the lint check after a code edit. Example:
     Module boundary check: npm run check:boundaries -->

Module boundary check: ____

## Review triggers
<!-- kb:optional -->
<!-- Optional. risk-areas.sh names the risk areas a change touches, from the
     changed paths and lines. The quick-lane gate, task-size.sh, the summary
     check, and the browser check in the test step of /baozi-build read those
     areas. Each area has built-in triggers in ${CLAUDE_PLUGIN_ROOT}/scripts/risk-areas.tsv, and they know
     common folder names, not every stack. Add a row when this project keeps
     a kind of code where no built-in trigger looks. A row adds to the
     built-ins and never removes one. An empty table means the built-ins
     alone, and this section may stay empty.
     /baozi-wiki looks in the code for these facts and proposes one row for
     each that no built-in trigger already matches:
       the folder migrations live in                          -> data
       UI template extensions, UI code outside /components/   -> accessibility
       how a route or handler is declared                     -> security, api
     Domain: data, api, security, or accessibility. A row naming anything
     else is ignored.
     Paths: parts of a path, separated by spaces. A changed path that contains
     one selects the area.
     Content: one extended regular expression, or blank. A changed line that
     matches it selects the area. Write a pipe inside it as \|.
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

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
