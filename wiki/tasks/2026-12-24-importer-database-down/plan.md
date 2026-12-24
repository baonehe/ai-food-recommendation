# Plan for importer-database-down

> [!SUCCESS] Approved
> Created `2026-12-24` · Updated `2026-12-24` · Kind `fix` · Risk `low` · Requirement `1938149511 5386`

## Agreed scope

- Files: `apps/backend/app/db.py`, `apps/backend/app/importer.py`, `apps/backend/tests/test_importer_cli.py`, `wiki/operations/commands.md`, `wiki/CONVENTIONS.md`
- In scope: one line and exit code 3 when the import cannot reach the database or loses it, and the exit codes written beside the import command
- Out of scope: other database errors, the Alembic output, retries, and the API

## Options considered

### Option A: `Classify the error`

Catch `OperationalError` around both connections and ask one predicate whether the database is unavailable: the connection was invalidated, or the driver's error has no SQLSTATE. Anything else is raised again. It costs a small dependency on two fields of SQLAlchemy and psycopg, measured in [the root cause report](root-cause.md).

### Option B: `Ask the database again`

On any `OperationalError`, open a fresh connection. If that fails, print the line and exit 3, else raise the first error again. It needs no knowledge of error fields. It costs up to 3 more seconds on each failure, and a database that restarts in between is reported with today's traceback and exit 1.

### Recommendation

Option A, because its answer depends on the failure that happened and not on the state of the database a moment later.

## Breakdown

1. An import that cannot connect prints `database unavailable: check that it is running and that DATABASE_URL is correct` to stderr and returns 3. Change `test_an_import_without_a_usable_database_fails` to expect it for a stopped database, a wrong password, and a missing database, and to find no host, port, database name, user, or password in the line. Add `is_unavailable` to `app/db.py`, true when the error has no SQLSTATE, and one `try` around both connections in `main()`. Beside it, a guard test that an invalid file still exits 1 with the database down, and the unchanged lock and older-schema tests (AC1, AC2, AC3, AC5, AC6)
2. An import that loses the database midway ends the same way and changes no row. The new test ends the import's own session during the read and during the write, and closes the scratch database to connections between the two. The two cases that end the session fail until `is_unavailable` also accepts an invalidated connection (AC4)
3. List exit codes 0, 1, 2, and 3 beside the import command in `wiki/operations/commands.md`, and correct the sentence on the import script in `wiki/CONVENTIONS.md` (AC1). No test: documentation

## Proof

- AC1 → `apps/backend/tests/test_importer_cli.py::test_an_import_without_a_usable_database_fails`
- AC2 → `apps/backend/tests/test_importer_cli.py::test_an_import_without_a_usable_database_fails`
- AC3 → `apps/backend/tests/test_importer_cli.py::test_an_import_without_a_usable_database_fails`
- AC4 → `apps/backend/tests/test_importer_cli.py::test_an_import_that_loses_the_database_writes_nothing`
- AC5 → `apps/backend/tests/test_importer_cli.py::test_an_invalid_file_is_reported_with_the_database_down`
- AC6 → `apps/backend/tests/test_importer_cli.py::test_an_import_blocked_by_a_lock_writes_nothing` and `apps/backend/tests/test_importer_cli.py::test_an_import_into_an_older_database_fails`

## Constraints met

- C1 → the line is a fixed text and never includes the driver's message (item 1)
- C2 → only an unavailable database returns 3, and every other error is raised again (item 1)
- C3 → the write stays in its one transaction, and the test compares every stored row (item 2)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/db.py`: the predicate that tells an unavailable database from other errors
- `apps/backend/app/importer.py`: the catch, the line, and exit code 3
- `apps/backend/tests/test_importer_cli.py`: the changed test and two new ones
- `wiki/operations/commands.md`: the four exit codes
- `wiki/CONVENTIONS.md`: the sentence that says the import script has no error boundary
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/importer.py:31-35`: a lowercase one-line message to stderr, then a returned exit code
- `apps/backend/app/graphql/schema.py:193-199`: where the API turns the same error into "Database unavailable"
- `apps/backend/tests/test_importer_cli.py:292-312`: the import as a subprocess against a broken address, with the stored rows compared
- `apps/backend/tests/test_importer_cli.py:212-255`: wrapping `write_catalog` to act in the middle of an import

## Blast radius

- `apps/backend/tests/test_importer_cli.py:240-244` and `:271-272`: expect `OperationalError` to leave `main()` on a deadlock or a lock. PostgreSQL gives both a SQLSTATE, so they are raised again. The lock timeout was measured, and the deadlock was not run
- `apps/backend/app/db.py`: gains a function, and `get_engine` and `get_database_url` do not change. Checked by reading
- No script, CI workflow, Dockerfile, or `render.yaml` runs the import or reads its exit code. Checked by a search

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`

## Test seams

- The import as a subprocess: catches the exit code, the exact stderr, and a leaked traceback. Misses a database lost midway
- `importer.main` in-process on a scratch database: catches a loss during and between the two connections, and the stored rows. Misses a loss during the commit itself, which no test drives (K2)

## Risks

- Riskiest: item 1, because a predicate that is too wide would report a lock timeout as an unavailable database
- A later psycopg could set a SQLSTATE on a failed connection. The tests of item 1 run against a real server and would fail (K1)

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Related

- [The requirement](requirement.md)
- [The root cause report](root-cause.md)
