# importer-large-file

> [!SUCCESS] Agreed
> Created `2026-12-25` · Updated `2026-12-25` · Kind `fix`

## What the client asked for

fix: an import of a file with more than 65,535 dishes ends with "database unavailable" and exit 3 while the database is up. The review of 2026-12-24-importer-database-down left this open as a 🟢 at apps/backend/app/db.py:27.

## What this actually means

The person who runs the import of a very large file is sent to check a database that is fine, and running the file again, as exit code 3 advises, fails the same way every time. After the change, the import no longer fails because of how many dishes or restaurants the file holds, and `database unavailable` with exit code 3 appears only when the database really cannot be reached or was lost.

```mermaid
flowchart TD
  A[Run the import on a valid file] --> B{Database available until the write ends?}
  B -->|no| C[One line: database unavailable · exit 3]
  B -->|yes| D{Another database error?}
  D -->|yes| E[Traceback · exit 1 · nothing written]
  D -->|no| F[Counts · exit 0 · whole file stored]
```

## Affected users and systems

- The owner, who runs the import in a terminal
- The import command of the backend. The API and the frontend are not touched

## Constraints

- C1: An import still writes its whole file or nothing
- C2: The `database unavailable` line and the meaning of exit codes 0, 1, 2, and 3 in `wiki/operations/commands.md` stay as they are
- C3: The limits of 5 seconds per statement and 2 seconds per lock wait stay as they are

## Acceptance criteria

- [ ] AC1: With the database up, an import of a valid file with 65,536 dishes prints its counts, exits with 0, and leaves every dish of the file stored and visible
- [ ] AC2: The largest number of parameters the import sends in one statement is the same for a file with one restaurant or dish and for a file with many, so the number of restaurants does not stop an import either
- [ ] AC3: A restaurant or dish that is missing from a new file is still hidden, and is visible again after an import of a file that holds it
- [ ] AC4: When the client library refuses to send a query while the database is up, such as a query someone adds later with more than 65,535 parameters, the import fails with that error as a traceback and exit code 1, never prints `database unavailable`, and leaves the stored catalog unchanged
- [ ] AC5: With a database that accepts no connection, a wrong password, a database name that does not exist, or a database lost during the import, the import still prints only the `database unavailable` line as its error, exits with 3, and leaves the stored catalog unchanged

## Out of scope

- The speed of the import. The file of 65,536 dishes took about 45 seconds before the error, and this task does not make it faster
- A maximum number of rows for a file
- The API's own `DATABASE_UNAVAILABLE` error, which has the same weakness at `apps/backend/app/graphql/schema.py:196` but no query that reaches it. It stays recorded in [the root cause report](root-cause.md)
- A shorter message for other database errors

## Areas of concern

- K1: The request says more than 65,535 dishes, and the smallest number that fails is 65,535, because the statement sends one more parameter beside the ids · Owner: the project owner · Resolved: the criteria do not depend on the exact number
- K2: The request names only the false message, but correcting the message alone leaves a large file impossible to import, with a traceback of over a million characters · Owner: the project owner · Resolved: this task fixes both, so the file imports and the message is right
- K3: A large enough file could pass the limit of 5 seconds per statement in C3 · Owner: the project owner · Resolved: accepted, because the statement that hides dishes took 1.29 seconds for 1,048,575 ids, the most rows an `.xlsx` sheet holds under its header. No whole file of that size was imported

## Open questions

## Questions asked

- What is the problem? A false `database unavailable` and exit code 3 while the database is up. Source: the request
- Who is affected? The project owner, who runs the import. Source: the requirement of 2026-12-24-importer-database-down
- Why now? The review of that task left the finding open. Source: the request. No source file needs it today, since the list holds 445 rows. Source: that review
- Q1: Must a large file import, or is a correct error enough? It must import, and the error must be right too
- Q2: What happens to the two other places with the same cause? The restaurants of the import are fixed in this task, and the API is recorded only
- Q3: Is there a deadline? No

## Recorded rules checked

None: the project has no `wiki/domain/` page. `wiki/CONVENTIONS.md`, `wiki/operations/commands.md`, `wiki/specs/dish-spice-level.md`, and `docs/PRD.md` were read instead, and the request conflicts with none of them.

## Root cause

The import sends one parameter per dish in a single statement, the client library refuses more than 65,535 of them, and the import mistakes that refusal for a connection that never opened, see [the report](root-cause.md).

## Test fixture

- Accounts: none, the import has no login
- Seed state: none. `import success` creates a scratch database, migrates it, and drops it. `import failure` uses a closed port
- Files: none from the project. [The probe](live/probe.py) writes a workbook in the import template to a temporary folder, with 100 dishes per restaurant
- Commit `ba4f31f`, in the running `backend` container
- Steps:
  1. `import success`: on the scratch database, import 65,536 dishes with `--no-geocode`, then count the visible and hidden dishes
  2. `import failure`: point `DATABASE_URL` at a closed port on 127.0.0.1 and import one dish with `--no-geocode`

## Related

- [The root cause report](root-cause.md)
- [The task whose review found this](../2026-12-24-importer-database-down/requirement.md)
