---
name: data
triggers: migration repositor .sql /models/ /entities/
knowledge-refs: CONVENTIONS.md
---

# Data

## Blocking 🔴

- Does a migration drop a column, drop a table, or change a type with no rollback path?
- Is a migration non-reversible while `CONVENTIONS.md` requires reversibility?
- Does an `UPDATE` or `DELETE` run with no `WHERE` clause, or an ORM bulk update or delete run with no filter?
- Is there a query inside a loop?
- Does a write span multiple tables without a transaction where it should?
- Does a migration rename or retype a column in place, in the same deploy that starts reading/writing the new shape, instead of expand (add nullable) → migrate (backfill, dual-write) → contract (drop old, later deploy)?

## Should fix 🟡

- Is a column used for filtering or joining without an index?
- Does a new table follow the existing schema for naming, keys, soft delete, and timestamps?
- Does a `SELECT *` cross a layer boundary?
- Does a migration, seed, or fixture invent a plausible-looking value for a field with no real source data, instead of leaving it null or flagged as unknown?
- Does a backfill touch many rows in one statement instead of running in throttled batches off the hot path?

## Suggestion 🟢

- Would a partial or composite index serve this query better?
- Is the data being fetched wider than the caller needs?
