# Review brief of dish-spice-level

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Round `5`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

Every dish now has a spice level from 0 to 3: a migration gives one to each stored dish, the import file sets it through a required `do_cay` column, and anyone can read it with the new `dish(id)` field. The API also refuses any request with more than 100 fields or 100 aliases.

```mermaid
flowchart TD
  A["Deploy runs migration 0003"] --> B{"Name holds the word cay or ớt?"}
  B -->|"yes"| C["Level 2"]
  B -->|"no"| D["Level 0"]
  E["Owner imports a file"] --> F{"do_cay is 0 to 3 in every row?"}
  F -->|"no"| G["Each bad row printed, nothing written"]
  F -->|"yes"| H["Level from the file"]
  C --> I["Level stored in dishes.spice_level"]
  D --> I
  H --> I
  J["Client sends dish(id)"] --> K{"At most 100 fields and 100 aliases?"}
  K -->|"no"| L["BAD_REQUEST, database not read"]
  K -->|"yes"| Q{"Valid id?"}
  Q -->|"no"| L
  Q -->|"yes"| M["Read one row by id"]
  I --> M
  M -->|"found"| N["Id, name, and spice level"]
  M -->|"not found"| O["NOT_FOUND"]
  M -->|"no database"| P["DATABASE_UNAVAILABLE"]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Can one small anonymous request still freeze the backend? → Yes · a 2.4 KB request with 98 fields inside 99 nested `... { }` passes both new limits and blocked every other request for about 22 seconds, measured in process and not on a running server.
- (!) Can we go back to the previous version after the deploy? → No · an older image lacks the file `0003` that the database then records, so `alembic upgrade head` stops and the backend does not start, which was read in Alembic's source and not run.
- (!) Can a stranger read any dish? → Yes, until M3 · `dish` checks no token and also returns hidden dishes, as the approved spec says, and the roadmap has M3 put it behind a token.
- (!) Will an import file made for the old template still work? → No · a file without `do_cay` prints `missing columns: do_cay` and writes nothing, so the owner must add the column before the next import.
- Can a failed migration leave the data half changed? → No · `test_a_failed_migration_changes_nothing` makes the backfill fail, then finds the revision, columns, constraints, and rows as they were.
- Do the tests pass on the final code? → Recorded, yes · `full-check.tsv` records a pass of both test suites, lint, and the frontend build after the last code change, and review round 5 itself ran only the 59 GraphQL `dish` and introspection tests.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Schema change and backfill in one transaction

A backfill gives a value to rows that existed before a new column. When it shares one transaction with the schema change, the database keeps both or neither.

`0003` adds `spice_level` with a temporary default of 0, drops the default, adds the check `dishes_spice_level_range`, and then sets level 2 on the matching ids with one `UPDATE`. With the default gone, the database refuses an older import command that leaves the level out.

### Matching Vietnamese words by their letters

The same accented letter can be stored as one character, or as a letter followed by separate accent marks. Unicode normalization turns both into one form, so they compare as equal.

The migration puts each name and its pattern into the NFC form, then looks for `cay` or `ớt` with no letter or digit directly before or after. "Lẩu (cay)" and "cay_1" get level 2, while "Trái cây" and "Cay2" get 0. The match runs in Python, so it does not depend on the collation of the production database.

### Refusing bad input before the database

A public field can check the shape of its input first, so bad input never costs a database read.

`dish` accepts only an id that fully matches `[1-9][0-9]{0,18}` and is at most 9223372036854775807. The tests send ten invalid ids, among them `1 or 1=1` and one of 10,000 digits, also with the database unreachable, and expect `BAD_REQUEST` each time.

### A cheap check that runs before the expensive ones

A GraphQL server validates a query with a list of rules before any field runs, and some rules cost far more than others. Running a cheap limit alone first means a refused request never pays for the expensive rules.

`RequestLimitFirst` runs `RequestLimit` alone, before every other rule and whatever `GRAPHQL_INTROSPECTION` is. The rule counts each field and each alias written in the document once, without following fragment spreads, and refuses more than 100 of either. The tests make graphql-core's slow field comparison raise an error, and the two oversized requests of round 4 are still refused with `BAD_REQUEST`, so the comparison never ran.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

The owner sets how spicy each dish is in the import file, and an API client that knows a dish's id can read it. No screen, search, or agent uses the level yet.

```mermaid
flowchart LR
  subgraph Before
    A1["Owner imports a 15-column file"] --> A2["Dish stored with no spice level"]
    A2 --> A3["No API field returns a dish"]
  end
  subgraph After
    B1["Owner imports a 16-column file with do_cay"] --> B2["Dish stored with a level from 0 to 3"]
    B2 --> B3["Client reads the level with dish(id)"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- The freeze is reduced, not closed. Nested inline fragments, fragment spreads, and the size of a request still have no limit, and `docs/architecture/backend.md` lists all three. The problem is older than this task: the code on `main` has no request limit at all. It has to be fixed before `dev` is released to `main`.
- The limits of 100 fields and 100 aliases cover the whole schema, so a larger request is refused even when it never asks for `dish`. The largest standard introspection query has 72 fields and still fits.
- One request can still read up to 99 dishes, when the aliased `dish` fields share one fragment.
- The migration guesses from the name: "Mì không cay" gets level 2, and a spicy dish whose name does not say so gets 0. A hidden dish may keep its guess for good, and nothing marks a level as guessed.
- The deploy is one-way: there is no down-migration, so recovery is a fix deployed forward that keeps `0003`. `docs/deploy.md` does not say this.
- `dishes` stays locked until the migration commits, and an import that waits more than 2 seconds for the lock stops with an error.
- When two migrations run at once, one fails, and its backend starts only on the next attempt.
- The import template has no value for an unknown level, so the owner must choose one for every dish.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-22: Match the names in Python inside the migration, not in SQL, because the collation of the production database is not recorded.
- 2026-12-22: Keep the backfill in the schema transaction, against the migration playbook, so a failed migration changes nothing.
- 2026-12-22: Write no down-migration, because `wiki/CONVENTIONS.md` forbids it.
- 2026-12-22: Leave `dish` public until M3, an exception to the rule that every new field needs a token.
- 2026-12-22: Do this as one task of up to 20 files, above the project's limit of 15.
- Round 1: Limit a request to 100 aliases for the whole schema, first with Strawberry's `MaxAliasesLimiter`.
- Round 2: Replace it with a rule of our own, because the library's version follows every fragment spread again and let a request of about 1 KB block the event loop.
- Round 3: Fix the introspection stall in its own task, `2026-12-23-introspection-depth`, and bring it here by merging `dev`, because the defect was already on the base.
- Round 4: Run the limit before every other rule and count fields as well as aliases. The user chose this, and the build chose the number 100 for fields without asking.
- 2026-12-23: Accept the remaining 🟡 of round 5 here. The user chose to close every kind of validation stall together in a separate bug task, before `dev` is released to `main`. That task has no folder in `wiki/tasks/` yet.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** Put the schema change and the backfill in one transaction when the table is small and a half-finished result is worse than a short lock.
- **Where it stops.** On a large or busy table the lock would block other work for too long, so a backfill in batches outside the schema transaction fits better.
- **To practise.** On a local checkout, replace both lookarounds of `SPICY_NAME` in `0003` with `\b`, run `apps/backend/tests/test_dish_spice_level_migration.py`, explain why "cay_1" now gets level 0, and undo the edit.

Keywords: `transactional DDL` · `Unicode normalization` · `GraphQL validation cost`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Review](review.md)
- [Requirement](requirement.md)
- [Plan](plan.md)
- [Progress, with the measured requests](progress.md)
- [Test report](test-report.md)
- [dish-spice-level spec](../../specs/dish-spice-level.md)
