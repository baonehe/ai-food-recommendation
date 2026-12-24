# Root cause of importer-large-file

> [!QUOTE] Recorded
> Created `2026-12-25` · Updated `2026-12-25`

## 2026-12-25

### Root cause

`write_catalog` hides the dishes missing from the file with `dishes.c.id.not_in(dish_ids)` at `apps/backend/app/repositories/catalog.py:167`, which binds one parameter per imported dish, and the client library refuses to send a statement with more than 65,535 parameters. `is_unavailable` at `apps/backend/app/db.py:25-29` then reads every `OperationalError` without a SQLSTATE as a connection that never opened, so a refusal on a healthy connection becomes `database unavailable` and exit 3. The query came with `a884380`, the predicate with `6e50fea`.

Proof: `baozi live-check run --before` of `import success` with 65,536 dishes printed `exit 3 after 45.8 s`, the `database unavailable` line, and `database answers: 0 visible dishes, 0 hidden dishes`, in [the log](live/import-success-1.log). [boundary.py](live/boundary.py), run in the `backend` container, printed for the statement alone:

| Ids | `not_in`, one parameter per id | One array parameter |
| --- | --- | --- |
| 65,534 | Runs in 0.50 s | Not measured |
| 65,535 | `OperationalError`, no SQLSTATE, `statement` set, connection still answers: `number of parameters must be between 0 and 65535` | Runs in 0.09 s |

`hidden=True` takes a parameter too, so the limit is 65,535 dishes, one lower than the request says.

### What the fix sets running

1. The hide step runs for large files, and the transaction commits. With one array parameter patched in memory, the 65,536-dish file ended with exit 0 in 44.9 s, the same file again in 45.0 s, and a 1-dish file after it left 1 visible and 65,535 hidden dishes. With 1,048,575 ids, the most rows an `.xlsx` sheet holds under its header, the statement took 1.29 s of the 5 s limit, by [facts.py](live/facts.py).
2. A query the client library refuses leaves `main()` as a traceback with exit 1. Real outages must still give exit 3. A closed port, an unknown host, a wrong password, and a missing database all gave `error.statement is None`, and a session the server ended gave `connection_invalidated`.
3. `error.statement is None` is not enough alone: an error raised during the commit has no statement either, measured as `IntegrityError` with SQLSTATE `23503`. The check for a missing SQLSTATE must stay.

The rules on these paths:

- `docs/PRD.md:127` and `docs/technical-design.md:259`: a dish or restaurant missing from the file is hidden, not deleted. Held by `apps/backend/tests/test_catalog_import.py:203-221`, with small lists only.
- `wiki/CONVENTIONS.md:52` and `wiki/operations/commands.md:49-54`: an unavailable database gives one fixed line and exit 3, and any other database error a traceback. Held by `apps/backend/tests/test_importer_cli.py`, where no test covers an error without a SQLSTATE on a healthy connection.
- `wiki/specs/dish-spice-level.md:55` and `:85`: with the database down or the password wrong, the import stops and writes nothing. Held by `test_an_import_without_a_usable_database_fails`.

Nothing records or enforces a limit on the parameters of one statement.

### Same cause elsewhere

- `apps/backend/app/repositories/catalog.py:161`: the same `not_in` for restaurants, so a file with 65,535 or more restaurants ends with the same false line and exit 3 · Verified: run
- `apps/backend/app/graphql/schema.py:196`: `read_database` turns every `OperationalError` into `DATABASE_UNAVAILABLE`, a refused query included. Nothing reaches the user today, because its callers bind one value each · Verified: run, with a made-up query

### Fix at the root

One private helper in `apps/backend/app/repositories/catalog.py` passes the ids as one array parameter, and both hide statements use it. `is_unavailable` accepts a missing SQLSTATE only when the error belongs to no statement. `wiki/CONVENTIONS.md` records that a list whose length depends on the data goes to a statement as one array parameter. A test compares the largest parameter count of a small and a larger import, so it fails when a new query in `write_catalog` binds one parameter per item.

`schema.py:196` is not part of the fix. `test_app_info.py` and `test_app_meta.py` expect `DATABASE_UNAVAILABLE` when a lock blocks the query, so the import's predicate would break them.

## Related

- [The requirement](requirement.md)
