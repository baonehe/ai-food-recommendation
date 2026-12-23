# Plan for dish-spice-level

> [!SUCCESS] Approved
> Created `2026-12-22` · Updated `2026-12-22` · Kind `migration` · Risk `high` · Requirement `4082928582 8388`

<!-- `baozi task-advance` writes the status line from state.yml, Approved once
     the user approves the plan. Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity · design-parity ·
     upgrade · migration · observability.
     Requirement: the checksum of the requirement this plan answers, which
     `baozi task-advance` writes when the plan is approved. Once requirement.md
     changes, plan-gate.sh refuses the plan until /baozi-plan plans it again. -->

## Agreed scope

The user answered `Q1: yes` on 2026-12-22 to this scope:

**Tạo mới (3)**
- `apps/backend/alembic/versions/0003_add_dish_spice_level.py`: thêm cột và gán mức cho các món đã lưu
- `apps/backend/tests/test_dish_spice_level_migration.py`: test migration
- `apps/backend/tests/test_graphql_dish.py`: test field `dish`

**Sửa code (4)**
- `apps/backend/app/catalog.py`: `Dish` có thêm mức cay
- `apps/backend/app/services/catalog_rows.py`: cột `do_cay` bắt buộc, số nguyên từ 0 đến 3
- `apps/backend/app/repositories/catalog.py`: ghi mức cay khi import, đọc một món theo id
- `apps/backend/app/graphql/schema.py`: field `dish(id: ID!): Dish`

**Sửa test (4)**
- `apps/backend/tests/conftest.py`
- `apps/backend/tests/test_catalog_rows.py`
- `apps/backend/tests/test_catalog_import.py`
- `apps/backend/tests/test_importer_cli.py`

**Sửa tài liệu (7)**
- `docs/PRD.md`
- `PRODUCT.md`
- `docs/technical-design.md`
- `docs/architecture/README.md`
- `docs/architecture/backend.md`
- `docs/roadmap.md`
- `wiki/GLOSSARY.md`

**Hành vi trong scope**
- Đủ AC1 đến AC17.
- Test nào phải commit dữ liệu (migration, hai import cùng lúc) sẽ tạo một database tạm trên Postgres của Compose rồi xóa đi. Dữ liệu trong DB local của bạn không bị đụng tới.
- Khi build, migration `0003` được chạy trên DB local, hiện có 0 món theo C2.

**Ngoài scope**
- Mọi mục trong **Out of scope** của requirement.
- `alembic/env.py`, `Dockerfile` và lệnh khởi động.
- Frontend và `apps/frontend/src/gql/`.

## Options considered

The spec fixes the column, the import rule, and the API. What it leaves open is how the migration applies the matching rule of UC3 to the stored names.

### Option A: `Match the names in Python inside the migration`

`0003` changes the schema, reads `id` and `name` of every dish, matches each name with the standard library (`unicodedata.normalize` to NFC, then a case-insensitive `re` pattern), and sets level 2 on the matching ids with one `UPDATE`, all in Alembic's transaction.

Costs: every name travels to the migration process, about 500 rows by the size `docs/technical-design.md` gives. It cannot run in Alembic's offline `--sql` mode, which no command of this project uses.

### Option B: `Match the names in SQL`

`0003` changes the schema and runs one `UPDATE dishes SET spice_level = 2 WHERE normalize(name, NFC) ~* '…'`.

Costs: less code, and no name leaves the database. But whether `Ớ` equals `ớ`, and which characters count as letters, follow the collation the database was created with. Local runs `postgres:17`, and nothing in the repository records the version or the collation of production. Naming a collation in the statement makes it depend on that collation being installed there.

### Recommendation

Option A, because its result does not depend on the production database's collation, which the project has not recorded and the tests cannot see.

## Breakdown

Items 1 to 3 leave the Compose database at `0002`. Do not restart the backend container or run `docker compose up` before item 2 is green, since its start command applies `0003`, and Alembic does not run an edited revision again.

Item 4 starts with `docker compose exec -T backend uv run alembic upgrade head`, once. The tests of `test_catalog_import.py` need it, because they write to the Compose database inside a transaction they roll back.

1. **Schema: `dishes` requires a spice level from 0 to 3** (AC2, AC5)
   - Test support in `conftest.py`:
     - `run_alembic(url, *args)` runs `python -m alembic` as a subprocess in `apps/backend` with `DATABASE_URL=url`, and returns the completed process.
     - `scratch_database` creates a database with a random name on the server of `DATABASE_URL`, yields its URL with the real password, and drops it `WITH (FORCE)` even when the test fails.
     - `migrated_database` upgrades a scratch database to `head`, points `DATABASE_URL` at it, and clears the `get_engine` cache before and after.
   - Tests: upgrading an empty database from `0002` to `head` exits 0 and records revision `0003`. A direct write of -1, of 4, and of null, and an insert with no level, each raise `IntegrityError`.
   - Code: revision `0003`, down revision `0002`. Add `spice_level` integer not null with server default 0, drop the default, then add the check `dishes_spice_level_range`, `spice_level between 0 and 3`. No `downgrade()`.

2. **Backfill: every stored dish gets the level of the matching rule, or nothing changes** (AC1, AC3, AC4)
   - Tests, each on a database at `0002` that holds dishes:
     - Visible and hidden dishes with every name of AC1 get their level. So do these names from the rule of UC3: "GÀ XÀO ỚT", "Mì-cay-tê", and "cay_1" get 2, and "Cayenne", "Cay2", and "Cá cày" get 0. "Gà xào ớt" is stored in NFC and in NFD. Every other column of every dish equals its value before.
     - A trigger that raises on an update of `dishes` makes the upgrade fail after the schema statements. The exit code is not 0, and the revision, the columns and constraints of `dishes`, and its rows equal those before. Without the trigger, the next upgrade succeeds.
     - An upgrade with a URL no database answers exits with a code other than 0. This case passes before the change.
     - The test holds an exclusive lock on `dishes`, starts two `alembic upgrade head` processes, waits until `pg_stat_activity` shows both waiting for a lock, and releases it. One exits 0, the other exits with an error, every level follows the rule, and a third run exits 0 and changes nothing.
     - The shell command of `CMD` in `Dockerfile` does not start `uvicorn` when `alembic` fails, and starts it when `alembic` succeeds. The command calls both by the absolute prefix `/opt/venv/bin/`, so the test replaces that prefix with a temporary folder of stub programs, and asserts that none is left before it runs the command. The real Alembic never runs. This case passes before the change.
   - Code, after the schema statements of the same `upgrade()`: select `id` and `name`, match the NFC form of each name against `cay` or `ớt` with no letter or digit directly before or after, ignoring case, and set level 2 on the matching ids. An underscore is not a letter or a digit, so plain `\b` is wrong. Put the pattern text through the same NFC step. Send the ids as one array parameter, so their number has no limit. Declare the table inside the migration and import nothing from `app`.

3. **Import file: `do_cay` is required and holds a whole number from 0 to 3** (AC7, AC8)
   - Tests:
     - `test_importer_cli.py`, on `migrated_database` holding one imported dish: five rows with an empty cell, "cay", 1.5, -1, and 4 return 1 and print exactly `row 2, do_cay: is required`, `row 3, do_cay: must be a number`, `row 4, do_cay: must be a whole number`, then `must be between 0 and 3` for rows 5 and 6. A file without the column returns 1 and prints a line that contains `missing columns: do_cay`. The rows of `restaurants`, `opening_shifts`, and `dishes` equal those before. Seed the dish with SQL, since `write_catalog` stores the level only from item 4.
     - `test_catalog_rows.py`: 0, 3, "2" as text, and 2.0 are read as whole numbers, and `True` is refused.
   - Code: `do_cay` in `COLUMNS` after `chay`, a parser `spice_level_of(value: object) -> int` built on `number_of`, and a last field `spice_level: int` with no default on `Dish`. Give the `Dish(...)` calls of `test_catalog_rows.py` and `test_catalog_import.py`, and `VALID_ROW`, a level.

4. **Import write: the stored level is the level of the last import that committed** (AC6, AC9, AC10)
   - Tests:
     - `test_catalog_import.py`: a first import stores each level, and a second import with other levels replaces them.
     - `test_importer_cli.py`, on `migrated_database`: two threads run `importer.main` on two files that hold the same dishes of two restaurants with different levels, once in the same order and once in reversed order. The test first reads both files back and asserts that their levels differ. A barrier before `write_catalog` makes them overlap. `write_catalog` returns only while its transaction holds every row of the file, so the order of its returns is the commit order. At least one import returns 0, and every dish holds the level of the last import that returned 0.
     - An import whose dish row another transaction holds raises `OperationalError`, and none of its rows is stored, including a new dish that comes before the locked one.
     - `importer.main` on a scratch database at `0002` raises an error and leaves the rows unchanged. This is the newer command on an older database of E16.
     - `python -m app.importer` as a subprocess exits with a code other than 0 when the database is stopped and when the password is wrong, and the rows are unchanged. These cases pass before the change.
   - Test support: `write_workbook` gives each call its own path. Today every call writes `catalog.xlsx`, so a second file would replace the first.
   - Code: the `spice_level` column on the `dishes` table of the repository, and the level in both the inserted values and the conflict update of `write_catalog`.

5. **API: `dish` returns one dish with its level** (AC6, AC11, AC12, AC13, AC14, AC15)
   - Tests in `test_graphql_dish.py`, on `migrated_database` filled through `importer.main`:
     - A file with levels 0 to 3, then a second file with other levels: `dish` returns the id, the name, and the level of the latest file for each dish.
     - A dish missing from the last file is hidden and is returned with its level.
     - The reply is the same with no `Authorization` header and with a wrong token.
     - "abc", "0", "05", "-1", "9223372036854775808", "", "5\n", "١", a 10,000-digit id, and `1 or 1=1` give `BAD_REQUEST` and null data, also with the database unreachable, so none of them reaches it. "9223372036854775807" gives `NOT_FOUND`.
     - With the database unreachable, a valid id gives `DATABASE_UNAVAILABLE`, and the reply holds neither the password nor the host.
     - A query sent after `write_catalog` has written the new level and before its transaction commits returns the old level, and one sent after the import returns the new level, both with no `errors`.
   - Code:
     - Repository: a frozen dataclass `DishRecord(id, name, spice_level)` and `get_dish(dish_id: int) -> DishRecord | None`, which selects those three columns by primary key and does not filter on `hidden`.
     - Schema: a Strawberry type `Dish` with `id: strawberry.ID`, `name: str`, `spice_level: int`, and the field `dish(id: strawberry.ID) -> Dish | None`. The id must match `[1-9][0-9]{0,18}` in full and be at most 9223372036854775807. The read runs in a thread. Messages: `Invalid id`, `Dish not found`, `Database unavailable`.

6. **Documents describe the stored level and the public field** (AC16, AC17)
   - `docs/PRD.md`: `do_cay` in the import template, `0` not spicy, `1` mild, `2` medium, `3` very spicy, as the restaurant normally serves the dish. The paragraph after the profile table and the line under **Not in the MVP** say that the MVP stores and returns the level but does not use it in the profile, the search, or the agent.
   - `PRODUCT.md`: the same limit, in the line that says there is no spice setting. The claim that the data has no ingredients stays.
   - `docs/technical-design.md`: the column in the `dishes` row, `dish(id: ID!): Dish` and the `Dish` type in the contract, and `dish` as public until M3 beside `databaseReachable` in the `UNAUTHENTICATED` row and in the text before the contract.
   - `docs/architecture/README.md`: the same exception in 8.2, and spice level in the word list of 8.1.
   - `docs/architecture/backend.md`: `dish` is public until M3 in pattern 10, and runs in a thread in pattern 11.
   - `docs/roadmap.md`: M3 puts `dish` behind a token.
   - `wiki/GLOSSARY.md`: the spice level and its four values.
   - No test: no test of this repository checks the wording of these pages.

## Proof

- AC1 → `apps/backend/tests/test_dish_spice_level_migration.py::test_stored_dishes_get_the_level_of_the_matching_rule`
- AC2 → `apps/backend/tests/test_dish_spice_level_migration.py::test_an_empty_database_upgrades`
- AC3 → `apps/backend/tests/test_dish_spice_level_migration.py::test_a_failed_migration_changes_nothing`, `apps/backend/tests/test_dish_spice_level_migration.py::test_an_unreachable_database_fails_the_migration`, and `apps/backend/tests/test_dish_spice_level_migration.py::test_the_backend_starts_only_after_the_migration_succeeds`
- AC4 → `apps/backend/tests/test_dish_spice_level_migration.py::test_two_migrations_at_once_fill_the_levels_once`
- AC5 → `apps/backend/tests/test_dish_spice_level_migration.py::test_the_database_rejects_an_invalid_or_missing_level`
- AC6 → `apps/backend/tests/test_graphql_dish.py::test_dish_returns_the_level_of_the_latest_import`
- AC7 → `apps/backend/tests/test_importer_cli.py::test_each_invalid_spice_level_is_printed_and_nothing_is_written`
- AC8 → `apps/backend/tests/test_importer_cli.py::test_a_file_without_the_spice_level_column_is_refused`
- AC9 → `apps/backend/tests/test_importer_cli.py::test_an_import_without_a_usable_database_fails`
- AC10 → `apps/backend/tests/test_importer_cli.py::test_two_imports_at_once_each_write_all_or_nothing` and `apps/backend/tests/test_importer_cli.py::test_an_import_blocked_by_a_lock_writes_nothing`
- AC11 → `apps/backend/tests/test_graphql_dish.py::test_dish_returns_a_hidden_dish`
- AC12 → `apps/backend/tests/test_graphql_dish.py::test_dish_ignores_the_token`
- AC13 → `apps/backend/tests/test_graphql_dish.py::test_dish_rejects_an_invalid_id_before_reading_the_database` and `apps/backend/tests/test_graphql_dish.py::test_dish_reports_not_found`
- AC14 → `apps/backend/tests/test_graphql_dish.py::test_dish_reports_database_unavailable`
- AC15 → `apps/backend/tests/test_graphql_dish.py::test_dish_returns_the_old_or_the_new_level_during_an_import`
- AC16 → a read of the five pages against the sentences item 6 lists, recorded in `test-report.md`
- AC17 → a read of the two pages against the sentences item 6 lists, recorded in `test-report.md`

## Constraints met

- C1 → every edge case of the spec has a test in items 1 to 5, and the field and its codes are those of EP1 (item 5)
- C2 → the backfill is tested on a database that holds visible and hidden dishes, and on an empty one (item 2)
- C3 → the column has no default, so an older import command is rejected by the database, with no version check (item 1)
- C4 → the migration may hold its lock on `dishes` until it commits, and sets no lock limit (item 2)
- C5 → the schema statements and the backfill share one `upgrade()` and Alembic's one transaction (item 2)
- C6 → `0003` has no `downgrade()`, and production runs it only through the start command in `Dockerfile` (item 1)
- C7 → the code goes into `app/graphql/`, `app/services/`, and `app/repositories/` (item 5)
- C8 → only `re`, `unicodedata`, and installed packages are used, and `pyproject.toml` does not change (item 2)
- C9 → 18 files (item 6)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/alembic/versions/0003_add_dish_spice_level.py`: new revision with the column, its check, and the backfill
- `apps/backend/app/catalog.py`: `Dish` holds the level
- `apps/backend/app/services/catalog_rows.py`: `do_cay` is a required column with its own parser
- `apps/backend/app/repositories/catalog.py`: the import stores the level, and one dish can be read by id
- `apps/backend/app/graphql/schema.py`: the `Dish` type and the `dish` field
- `apps/backend/tests/conftest.py`: scratch database fixtures, `do_cay` in the valid row, and one path per workbook
- `apps/backend/tests/test_dish_spice_level_migration.py`: new tests of the migration and the start command
- `apps/backend/tests/test_graphql_dish.py`: new tests of the `dish` field
- `apps/backend/tests/test_catalog_rows.py`: parsing of `do_cay`, and `Dish` calls with a level
- `apps/backend/tests/test_catalog_import.py`: the stored level, and `Dish` calls with a level
- `apps/backend/tests/test_importer_cli.py`: refused files, a failing database, and concurrent imports
- `docs/PRD.md`: the import template and the MVP limits
- `PRODUCT.md`: the MVP limit on spice
- `docs/technical-design.md`: the column, the field, and the token exception
- `docs/architecture/README.md`: the token exception and the domain word
- `docs/architecture/backend.md`: `dish` is public until M3 and runs in a thread
- `docs/roadmap.md`: M3 puts `dish` behind a token
- `wiki/GLOSSARY.md`: the spice level and its values
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/alembic/versions/0002_create_catalog.py:1-8`: revision header, string ids, no `downgrade()`
- `apps/backend/alembic/versions/0002_create_catalog.py:62-67`: constraint names written by hand as `<table>_<meaning>`
- `apps/backend/app/services/catalog_rows.py:144-171`: `price_of` on top of `number_of`, one `ValueError` per reason
- `apps/backend/app/services/catalog_rows.py:263-269`: how a cell is read into `Dish`
- `apps/backend/app/repositories/catalog.py:114-138`: the dish upsert, where a column appears in both `values` and `set_`
- `apps/backend/app/repositories/app_meta.py:14-18`: a read that opens its own connection from `get_engine()`
- `apps/backend/app/graphql/schema.py:112-121`: input check before the database, `asyncio.to_thread`, and `OperationalError` to `DATABASE_UNAVAILABLE`
- `apps/backend/tests/test_app_meta.py:22-34`: the unreachable database fixture and the `get_engine` cache reset
- `apps/backend/tests/test_app_meta.py:80-109`: codes for invalid input and for an unreachable database, with no secret in the reply
- `apps/backend/tests/test_app_meta.py:112-124`: a second engine that holds a lock
- `apps/backend/tests/test_database_reachable.py:37-61`: a URL with a wrong password, built with `make_url`
- `apps/backend/tests/test_importer_cli.py:52-69`: running `importer.main` and reading its printed lines

## Blast radius

The change is safe because of one fact: Alembic runs every pending migration in one PostgreSQL transaction, so a failure or a second process leaves `dishes` either untouched or complete. **Unproven**: it was read in the source, `apps/backend/alembic/env.py:15-21`, `alembic/runtime/migration.py:409-415`, and `alembic/ddl/postgresql.py:79` of Alembic 1.20.1, and not run. The user declined a probe container on 2026-12-22, so the tests of item 2 are the first proof. The claim that two migrations at once end with the right levels is **unproven** in the same way.

Dependents outside the file list, each checked by reading:

- `apps/backend/app/importer.py:49-54` and `apps/backend/app/services/catalog_import.py:29-60` pass `Restaurant` values through and name no dish field. No change needed.
- An older import command against the new schema breaks the not-null rule, and a newer one against the old schema names a missing column. Both end in a traceback and a rolled back transaction, as E16 and C3 want.
- The backend version that still runs while Render deploys never reads `dishes`: `apps/backend/app/graphql/schema.py:10-11` imports no catalog code.
- A session that waits more than 2 seconds on the migration's lock gets `OperationalError` from the limits in `apps/backend/app/db.py:15-19`. Only an import can be that session before this version is live.
- `app_meta.schema_version` stays "1", so `appInfo` and its tests do not change.
- `apps/frontend/src/gql/graphql.ts:11-17` holds only the types of the two operations the frontend sends, so the codegen drift check of `.github/workflows/ci.yml:38-42` should stay green. The preset's source is not installed on the host and was not read, so CI is the proof.
- A running Compose backend reloads the new code before its database has `0003`. `dish` then answers `INTERNAL_ERROR` until item 4 runs the upgrade.
- No other code constructs `Dish`, runs SQL on `dishes`, or lists the schema's fields. Searched `Dish`, `dishes`, `COLUMNS`, `ten_mon`, `do_cay`, `spice`, `alembic`, and `catalog_rows` across the repository.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Base: `dev`
- Questions the build may raise: May a test commit data? Only in a scratch database, never in the Compose database. May a new container run a probe? No, by the user's answer of 2026-12-22, so the tests of item 2 check both unproven claims. What if item 2 shows that a failed or concurrent migration does not behave as planned? The build stops and asks, since `alembic/env.py` is outside the scope.

## Test seams

- `alembic upgrade` as a subprocess on a scratch database: catches the real revision, transaction, exit code, and concurrency. Misses the collation and version of production.
- The shell command of `CMD` with stub programs: catches a server that starts after a failed migration. Misses the Compose command, which is not mounted in the backend container, and Render itself.
- `importer.main` and `python -m app.importer` on a scratch database: catches parsing, printing, exit codes, transactions, and locks together. Misses the owner's real file.
- `POST /graphql` through `TestClient`: catches the contract, the codes, and masking. Misses the network and Render's proxy.
- `parse_sheet` with rows in memory: catches the accepted number forms. Misses how Excel stores a cell.

## Schema change

- Table: `dishes`: add `spice_level` integer, not null, no default once the migration ends, check `dishes_spice_level_range` as `spice_level between 0 and 3`, no foreign key. It is added with default 0, which gives stored rows their first value, and the default is dropped in the same transaction
- Index: None: `dish` reads by the primary key of `dishes`, and the backfill reads the whole table once
- Phase: expand: one deploy adds the column, its check, and the levels. The older backend may still run then and never touches `dishes`. An older import command is refused on purpose
- Backfill: level 0 comes from the temporary default, and one `UPDATE` sets level 2 on the names that match. One pass and not batches, inside the schema transaction, because AC3 wants a failed migration to change nothing (K1). A second `upgrade head` finds revision `0003` and does nothing

## Abuse cases

- An id far longer than a bigint, or just above its maximum → item 5
- An id that carries SQL, such as `1 or 1=1` → item 5
- An id in other digits or with a trailing line break, which a loose pattern accepts → item 5
- No token or a wrong token, which the spec allows until M3 → item 5
- Reading a hidden dish by guessing ids, which the spec allows → item 5
- An error reply that reveals the database host or password → item 5

## Risks

- Riskiest: item 2, because it rests on the two unproven claims of **Blast radius** and on a matching rule over Vietnamese text
- An older image cannot start once `0003` has run. If the new version fails after its migration, the older container that Render keeps serving stops for good at its next restart, and the free plan restarts an idle service. The way back is a fix deployed forward, as **Rollback** says
- The levels the migration sets are a guess from the name. A stored level of 0 may be wrong until an import holds the dish, and a hidden dish may keep it for good. The spec accepts this
- The backfill runs in the schema transaction, against the migration playbook, so `dishes` stays locked until it ends (K1). C4 sets no limit, and the table is small
- The task passes the project's limit of 15 files (K2). The user allowed 20 for this task
- `dish` is public, and one request may repeat it under many aliases, as it may with `appMeta` today. M3 must put the token on it, and item 6 writes that into the roadmap (K3)
- No down-migration exists (K4), so recovery is a forward fix
- Once the Compose database is at `0003`, a backend container started from a branch without that file, such as `dev` before the merge, stops at `alembic upgrade head`. Stay on this branch until the merge
- A test run that is killed can leave a scratch database on the Compose server. Its name starts with `test_`, so it is easy to find and drop
- A file made for the 15-column template stops importing on the day this ships. The owner adds `do_cay` in D1

## Rollback

One-way. Once `0003` has run in production, do not revert the whole merge and do not redeploy an older image. Both lack the file `0003` while the database records that revision, so `alembic upgrade head` stops with `Can't locate revision identified by '0003'` and the backend does not start. This was read in the source of Alembic 1.20.1, and not run.

- To undo the code, revert only the application code and keep `0003_add_dish_spice_level.py`. The reverted backend then starts, since it never reads `dishes`. A client that already uses `dish` loses the field, and the reverted import command is refused, because the column is required.
- To undo the schema, or to let the older import command write again, add a forward migration `0004`. Dropping the column loses every imported level, which then comes back only from the import file or from the matching rule.

## Related

- [Requirement](requirement.md)
- [dish-spice-level spec](../../specs/dish-spice-level.md)
- [Conventions](../../CONVENTIONS.md)
- [Architecture](../../ARCHITECTURE.md)
