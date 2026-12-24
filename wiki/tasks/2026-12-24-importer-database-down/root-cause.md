# Root cause of importer-database-down

> [!QUOTE] Recorded
> Created `2026-12-24` · Updated `2026-12-24`

## 2026-12-24

### Root cause

`main()` handles an unreadable file (exit 2) and invalid rows (exit 1), but nothing catches a database error around `apps/backend/app/importer.py:47-54`. When `engine.connect()` at `apps/backend/app/importer.py:48` fails, the exception leaves `main()`, so Python prints the traceback and exits with its default code 1, the code of invalid rows. The guard never existed: the file has one commit, `a884380`. Proof: `baozi live-check run --before` of `import failure` printed `sqlalchemy.exc.OperationalError ... Connection refused` and recorded exit 1, in [the log](live/import-failure-1.log).

### What the fix sets running

A new path: catch the error, print one line, exit 3. Its risk is catching too much, because `OperationalError` is wider than a database that is down. Measured with the installed SQLAlchemy 2.1.6 and psycopg 3.3.7:

| Failure | `orig.sqlstate` | `connection_invalidated` |
| --- | --- | --- |
| Closed port, unknown host, wrong password, missing database | None | False |
| Database closed to connections between two transactions | None | False |
| Session ended by the server during a write | `57P01` | True |
| Lock timeout | `55P03` | False |
| Statement timeout | `57014` | False |

The rules on this path:

- `wiki/specs/dish-spice-level.md:55` and `:85`: with the database down or the password wrong, the import exits non-zero and writes nothing. Held by `apps/backend/tests/test_importer_cli.py:292-312`, whose line 311 requires `OperationalError` in stderr and so must change.
- `wiki/specs/dish-spice-level.md:56`: an import that waits over 2 seconds for a lock stops with an error. Held by `apps/backend/tests/test_importer_cli.py:258-275`.
- `wiki/CONVENTIONS.md:59`: `DATABASE_URL` is never logged. No importer test holds it.
- `wiki/CONVENTIONS.md:52`: the import script has no error boundary. The fix makes this sentence partly outdated.

### Same cause elsewhere

- `apps/backend/app/importer.py:53`: a database that stops after the first read, such as during geocoding, gives the same traceback and exit 1 · Verified: run
- `apps/backend/alembic/env.py:17`: `alembic upgrade head` with the database down prints a traceback and exits 1. Not starting the backend is right, and only the output is long · Verified: run

### Fix at the root

The cause is local to the importer, the only command in `app/` that opens the database outside the GraphQL boundary. One predicate in `apps/backend/app/db.py` tells an unavailable database from other database errors, and one `try` in `main()` covers both connections. The lock test stays unchanged and fails when someone widens the catch.

## Related

- [The requirement](requirement.md)
