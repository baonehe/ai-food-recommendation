# importer-database-down

> [!SUCCESS] Agreed
> Created `2026-12-24` · Updated `2026-12-24` · Kind `fix`

## What the client asked for

fix: when the database is down, python -m app.importer imports/<file>.xlsx ends in a SQLAlchemy traceback with exit code 1, the same code as for invalid rows. It should print one line saying the database is unavailable and exit with code 3. Nothing else about the importer changes.

## What this actually means

The person who runs the import cannot tell "fix the file" from "start the database and run it again", because both end with exit code 1 and the second one buries its reason in a traceback. After the change, an import that cannot reach the database, or loses it on the way, says so in one line and ends with its own exit code, 3.

```mermaid
flowchart TD
  A[Run the import on a file] --> B{File readable?}
  B -->|no| C[cannot read ... · exit 2]
  B -->|yes| D{Every row valid?}
  D -->|no| E[One line per problem · exit 1]
  D -->|yes| F{Database available until the write ends?}
  F -->|no| G[One line: database unavailable · exit 3]
  F -->|yes| H{Another database error?}
  H -->|yes| I[Traceback as today · exit 1]
  H -->|no| J[Counts · exit 0]
```

## Affected users and systems

- The owner, who runs the import in a terminal
- The import command of the backend. The API and the frontend are not touched

## Constraints

- C1: The new line never holds the database address, name, user, or password. `wiki/CONVENTIONS.md` forbids logging `DATABASE_URL`
- C2: Every outcome other than an unavailable database keeps its output and exit code. Exit code 1 therefore still covers both invalid rows and other database errors
- C3: An import still writes its whole file or nothing

## Acceptance criteria

- [ ] AC1: With a valid file and a database that accepts no connection, the import prints exactly one line to stderr, which contains `database unavailable` and says to check `DATABASE_URL`, prints nothing to stdout, and exits with 3
- [ ] AC2: With a wrong password or a database name that does not exist, the import does the same as in AC1
- [ ] AC3: The line of AC1 holds no host, port, database name, user, or password
- [ ] AC4: When the database goes away after the import has connected, during its read, between the read and the write, or during the write before its commit, the import prints the line of AC1 as its only error, after any geocoding progress lines, exits with 3, and leaves the stored catalog unchanged
- [ ] AC5: With the database down, a file with an invalid row still prints that row and exits with 1
- [ ] AC6: With the database up, an import stopped by another database error, such as a lock wait that is too long or an older schema, fails with the same error as today and never with 3

## Out of scope

- The traceback of `alembic upgrade head` when the database is down. It stays recorded in [the root cause report](root-cause.md)
- A shorter message for other errors, such as a lock timeout, a deadlock, a statement timeout, an older schema, or a missing or malformed `DATABASE_URL`
- Retrying, or waiting for the database to come back
- The API's own `DATABASE_UNAVAILABLE` error

## Areas of concern

- K1: The request names a database that is down, and the import cannot tell a refused login from it by the error's fields, while `wiki/specs/dish-spice-level.md` treats the two alike · Owner: the project owner · Resolved: both print the line and exit with 3, and the line also says to check `DATABASE_URL`
- K2: If the connection drops during the commit itself, nobody can know whether the write was saved · Owner: the project owner · Resolved: the import exits with 3 and the line never claims that nothing was imported. Running the same file again is safe, because an import updates what is stored

## Open questions

## Questions asked

- What does done look like? One line that says the database is unavailable, and exit code 3. Source: the request
- What is not included? Everything else about the importer. Source: the request
- Q1: Does a wrong password also end with 3? Yes, with a line that also says to check `DATABASE_URL`
- Q2: What happens to the same traceback in `alembic upgrade head`? Record only
- Q3: Who asked, why now, and is there a deadline? The project owner, who runs the import and cannot tell a file to fix from a run to repeat. No deadline

## Recorded rules checked

None: the project has no `wiki/domain/` page. `wiki/CONVENTIONS.md` and `wiki/specs/dish-spice-level.md` were read instead, and K1 records what the spec says.

## Root cause

Nothing in the import command catches a failed database connection, so Python's default traceback and exit code 1 reach the user, see [the report](root-cause.md).

## Test fixture

- Accounts: none, the import has no login
- Seed state: none for `import failure`. `import success` creates a scratch database, migrates it, and drops it
- Files: none from the project. The probe writes a one-row workbook in the import template to a temporary folder, as the test suite does
- Commit `a4d6a71`, in the running `backend` container
- Steps:
  1. `import failure`: point `DATABASE_URL` at a closed port on 127.0.0.1 and import a valid file with `--no-geocode`
  2. `import success`: on the scratch database, import a valid file, then a file whose `do_cay` is 4

## Related

- [The root cause report](root-cause.md)
- [The spec that covers the import](../../specs/dish-spice-level.md)
