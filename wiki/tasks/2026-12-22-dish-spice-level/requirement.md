# dish-spice-level

> [!SUCCESS] Agreed
> Created `2026-12-22` · Updated `2026-12-22` · Kind `migration`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"SL1 of wiki/specs/dish-spice-level.md . The base branch is dev." (slice SL1: Spice level stored, imported, and returned)

## What this actually means

Nothing in the product knows how spicy a dish is. Every dish, including those already stored, must hold a spice level from 0 to 3, which the project owner sets through the import file and an API client can read for one dish by its id. It is needed before the real data is cleaned, so the file is prepared once.

```mermaid
flowchart TD
  A[Owner deploys the version] --> B{Every stored dish gets a level?}
  B -->|no| C[Data stays as it was, and the new version does not start]
  B -->|yes| D[Owner imports a file with a level for every dish]
  D --> E{Every row has a level from 0 to 3?}
  E -->|no| F[Each invalid row is printed, and nothing is written]
  E -->|yes| G[Each dish holds the level in the file]
  G --> H[API client asks for one dish by id]
  H --> I{Valid id, dish exists, database reachable?}
  I -->|no| J[An error code]
  I -->|yes| K[Id, name, and spice level]
```

## Affected users and systems

- Project owner: adds a level for every dish to the import file, and deploys the version
- API client: can read one dish with its level
- Database: every stored dish gains a level
- Import command: refuses files made for the 15-column template
- Backend API: gains one public read
- Frontend: unchanged

## Constraints

- C1: The behavior is that of the approved spec: UC1 to UC3, E1 to E16, and EP1
- C2: `dishes` holds 0 rows locally, counted on 2026-12-22, and 0 in production by the owner's answer. The change must still be right for a database that holds dishes
- C3: Only the import command writes `dishes`, and no API field reads it today. When the command and the database are on different versions, the database's own rejection is enough to stop the import, and no version check is required
- C4: The time `dishes` stays locked has no limit, and the deploy needs no maintenance window
- C5: The schema change and the levels of the stored dishes succeed or fail together
- C6: Production migrations run only through the Render deploy, and no down-migration is written
- C7: The code goes into today's backend folders, since R1 has not happened
- C8: No new dependency
- C9: The task may change up to 20 files, for this task only

## Acceptance criteria

- [ ] AC1: After the migration runs on a database holding visible and hidden dishes, "Mì cay", "MÌ CAY", "Lẩu (cay)", "Gà xào ớt" in both Unicode forms, and "Mì không cay" have level 2, "Trái cây" and "Phở bò" have level 0, and the other columns of every dish are unchanged · UC3, E14, E15
- [ ] AC2: The migration succeeds on a database with no dish · E11
- [ ] AC3: When the migration fails, the Alembic revision, the columns of `dishes`, and its rows are the same as before it ran, and the new backend version does not start · E12
- [ ] AC4: When two processes run the migration at once, every dish ends with the level the matching rule of UC3 gives it · E13
- [ ] AC5: The database rejects a direct write of -1, 4, or null as a dish's spice level, and an insert that leaves the level out, as an older import command sends · UC2, UC3, E16
- [ ] AC6: After an import of a file with the levels 0, 1, 2, and 3, `dish` returns the level in the file for each dish. After a second import with other levels, it returns the new ones · UC1, UC2
- [ ] AC7: When five rows hold an empty cell, the text "cay", 1.5, -1, and 4 under `do_cay`, the import prints one line per row with its number, the column name, and the reason, and the database is unchanged · E7
- [ ] AC8: A file without the `do_cay` column prints a line that contains `missing columns: do_cay`, and the database is unchanged · E8
- [ ] AC9: With the database down or the password wrong, the import exits with a non-zero code and writes nothing · E9
- [ ] AC10: When two imports of the same dishes with different levels run at once, each import that exits with 0 has written its whole file, each other one has written nothing, and every dish holds the level of the import that committed last · E10
- [ ] AC11: `dish` returns a hidden dish with its level · E3
- [ ] AC12: `dish` returns the same result with no token and with a wrong token, for as long as M3 has not shipped · E4
- [ ] AC13: `dish` returns `BAD_REQUEST` for the ids "abc", "0", "05", "-1", and "9223372036854775808", and `NOT_FOUND` for a valid id that no dish has · E1, E2
- [ ] AC14: With the database stopped, `dish` returns `DATABASE_UNAVAILABLE` · E5
- [ ] AC15: `dish` queries sent while an import changes the level return only the old or the new level, with no `errors` · E6
- [ ] AC16: `docs/PRD.md` lists `do_cay` in the import template. It and `PRODUCT.md` say that the MVP stores and returns the spice level but does not use it in the profile, the search, or the agent. The technical design holds the new column, the new field, and its exception to the token rule. `docs/architecture/README.md` names the same exception, and M3 in the roadmap says that it puts the field behind a token · UC1, UC2
- [ ] AC17: `docs/architecture/backend.md` says that `dish` is public until M3, as `docs/architecture/README.md` does, and `wiki/GLOSSARY.md` defines the spice level and its four values

AC1 to AC16 keep the ids and the words of the spec. AC17 is new here.

## Out of scope

- Any screen that shows the spice level
- Spice level in the profile, the search, the ranking, or the agent
- The planned `DishCard` type of the chat and the history
- Telling a level the migration set apart from one an import set, in the database or the API
- A query that lists dishes, and pagination
- Changing a spice level any way other than an import, once the migration has run
- The error code for an `id` variable that GraphQL itself refuses, such as null
- The backend restructuring R1
- Adding `do_cay` to the owner's real data file
- Importing dishes into production

## Areas of concern

- K1: The migration playbook fills stored rows outside the schema transaction, but AC3 wants a failed migration to change nothing · Owner: project owner · Resolved: AC3 wins. Running the migration again and finding nothing to do replaces the second backfill run
- K2: The change passes the 15-file limit of `wiki/CONVENTIONS.md` · Owner: project owner · Resolved: one task, up to 20 files
- K3: Every new API field needs a token, but this one is public · Owner: project owner · Resolved: public until M3, as the spec says
- K4: The playbook wants a down-migration, but `wiki/CONVENTIONS.md` forbids it · Owner: project owner · Resolved: the project's convention wins

## Open questions

## Questions asked

- Who needs this and why? The project owner sets the level through the import file, and an API client reads it for one dish by id (source: `wiki/specs/dish-spice-level.md`)
- What is done, and what is not included? AC1 to AC16 and Out of scope of the spec (source: the spec)
- Must another slice come first? No (source: `baozi spec-slice`)
- How many dishes are stored locally? 0 dishes and 0 restaurants at revision `0002` (source: a count on 2026-12-22)
- Which code reads and writes `dishes`? Only the import command writes it, and no API field reads it (source: the code)
- May the task pass the 15-file limit? Yes, one task of up to 20 files, for this task only
- Does production hold any dish? No import has run there, so 0. The migration must still be right for a database that holds dishes
- Is there a limit on how long `dishes` may be locked during the deploy? No, and no maintenance window is needed
- Why now, and is there a deadline? Before the real data is cleaned in D1, so the file is cleaned once with all 16 columns. No deadline
- Should the two documents the spec does not name change too? Yes, `docs/architecture/backend.md` and `wiki/GLOSSARY.md`, as AC17

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [dish-spice-level spec](../../specs/dish-spice-level.md)
- [Conventions](../../CONVENTIONS.md)
- [Use GraphQL](../../decisions/2026-11-03-use-graphql.md)
