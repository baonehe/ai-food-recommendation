# Plan for importer-large-file

> [!SUCCESS] Approved
> Created `2026-12-25` · Updated `2026-12-25` · Kind `fix` · Risk `low` · Requirement `4172406448 5900`

## Agreed scope

- Files: `apps/backend/app/repositories/catalog.py`, `apps/backend/app/db.py`, `apps/backend/tests/test_catalog_import.py`, `apps/backend/tests/test_importer_cli.py`, `wiki/CONVENTIONS.md`
- In scope: an import whose number of dishes or restaurants does not limit it, and `database unavailable` only for a database that is unavailable
- Out of scope: the speed of the import, a row limit, the API's error mapping, and the text of other errors

## Options considered

### Option A: `One array parameter`

Both hide statements send their ids as one PostgreSQL array, so a statement has the same number of parameters for any file. It costs one private helper of one line, and PostgreSQL receives the whole list in one value. With 1,048,575 ids, the most rows an `.xlsx` sheet holds under its header, the statement took 1.29 s.

### Option B: `A temporary table`

The import copies the ids it wrote to a temporary table and hides the rows that have no match there. No single value grows with the file. It costs a table to create, fill, and drop in every import, and two more statements that can fail.

### Recommendation

Option A, because it stays inside the 5 second limit for the largest file Excel can hold, so the extra table of Option B buys nothing.

## Breakdown

1. The number of parameters in a statement does not depend on the file. The new `test_a_larger_file_sends_no_larger_statement` records the parameters of each statement with a SQLAlchemy `before_cursor_execute` listener. It compares the largest count for one restaurant with one dish against one restaurant with 50 dishes, and against 50 restaurants with no dish, and fails today on both. Add the private helper `_not_among(column, ids)` to `catalog.py`, which returns `column != all_(literal(ids, ARRAY(BigInteger)))`, and use it in both hide statements. The unchanged `test_rows_missing_from_a_new_import_are_hidden_and_come_back` guards the hiding (AC1, AC2, AC3)
2. A query the client library refuses is not an unavailable database. The new `test_an_import_whose_query_is_refused_is_not_an_unavailable_database` wraps `write_catalog` to send a query with 65,536 parameters after the real write, and expects the `OperationalError` to leave `main()`, no `database unavailable` in stderr, and the stored rows unchanged. It fails today, because `main()` returns 3. In `is_unavailable`, a missing SQLSTATE counts only when `error.statement is None`. The check for a missing SQLSTATE stays, since an error during the commit has no statement either. The unchanged tests for a stopped, refused, lost, and pooled database guard exit code 3 (AC4, AC5)
3. Record in `wiki/CONVENTIONS.md`, under what a reviewer rejects, that a list whose length depends on the data goes to a SQL statement as one array parameter, never one parameter per item, and name the limit of 65,535 (AC2). No test: documentation

## Proof

- AC1 → `import success`, the live drive of 65,536 dishes
- AC2 → `apps/backend/tests/test_catalog_import.py::test_a_larger_file_sends_no_larger_statement`
- AC3 → `apps/backend/tests/test_catalog_import.py::test_rows_missing_from_a_new_import_are_hidden_and_come_back`
- AC4 → `apps/backend/tests/test_importer_cli.py::test_an_import_whose_query_is_refused_is_not_an_unavailable_database`
- AC5 → `apps/backend/tests/test_importer_cli.py::test_an_import_without_a_usable_database_fails` and `apps/backend/tests/test_importer_cli.py::test_an_import_that_loses_the_database_writes_nothing`

## Constraints met

- C1 → the write stays in its one transaction, and the test of item 2 compares every stored row (item 2)
- C2 → `importer.py` does not change, and only the predicate it asks gets narrower (item 2)
- C3 → the engine's options do not change, and the largest statement was measured at 1.29 s (item 1)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/repositories/catalog.py`: the helper that sends the ids as one array, used by both hide statements
- `apps/backend/app/db.py`: the narrower predicate
- `apps/backend/tests/test_catalog_import.py`: the test on statement size
- `apps/backend/tests/test_importer_cli.py`: the test on a refused query
- `wiki/CONVENTIONS.md`: the rule on lists in a statement
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/alembic/versions/0003_add_dish_spice_level.py:41-45`: ids sent as one `ARRAY(BigInteger)` parameter
- `apps/backend/app/repositories/catalog.py:181`: a private, fully typed helper at the bottom of the file
- `apps/backend/tests/test_catalog_import.py:203-221`: `write_catalog` on the `connection` fixture with `FIRST` and `SECOND`
- `apps/backend/tests/test_importer_cli.py:264-281`: an error that leaves `importer.main`, with the stored rows compared
- `apps/backend/tests/test_importer_cli.py:380-390`: wrapping `write_catalog` to act after the real write

## Blast radius

- The one fact: every real outage gives an error with no statement or an invalidated connection. Measured by running a closed port, an unknown host, a wrong password, a missing database, and a session the server ended
- `apps/backend/app/importer.py:59`: the only caller of `is_unavailable`. Checked by a search
- `apps/backend/app/graphql/schema.py:196`: does not use `is_unavailable`, so the API does not change. Checked by reading
- An empty list of ids hides every row, as `not_in` does today. Measured with an array of 0 ids
- The helper passes `mypy` in strict mode. Checked by running it

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`

## Test seams

- `write_catalog` on a scratch database with a statement listener: catches any statement that grows with the file, in a fast test. Misses the 65,535 limit itself
- `importer.main` in-process on a scratch database: catches a wrong exit code and a changed catalog. Misses the size of a real file
- The live drive of 65,536 dishes: catches the limit from end to end, in about 50 seconds. Misses a file with that many restaurants, where only the statement was measured

## Risks

- Riskiest: item 1, because AC1 rests on the array form, and another statement that grows with the file would still stop it
- A predicate that is too narrow would turn a real outage into a traceback. The unchanged tests of item 2 would fail
- An import near the most rows Excel allows was not run from end to end, only its largest statement (K3)
- A network that drops without closing the connection was not measured, as in the task before this one

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Related

- [The requirement](requirement.md)
- [The root cause report](root-cause.md)
