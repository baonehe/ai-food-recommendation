# Review brief of importer-database-down

> [!NOTE] Draft
> Created `2026-12-24` · Updated `2026-12-24` · Round `2`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

When the import cannot reach the database, or loses it before the write ends, it now prints one fixed line to stderr and exits with 3, where it used to end in a traceback and exit with 1.

```mermaid
flowchart TD
  A["File read, every row valid"] --> B["Connect and read the stored coordinates"]
  B --> C["Geocode the restaurants without coordinates"]
  C --> D["Connect and write the catalog in one transaction"]
  D -->|no error| E["Print the counts · exit 0"]
  B -->|database error| F{"is_unavailable?"}
  D -->|database error| F
  F -->|"connection lost, or never made"| G["database unavailable line · exit 3"]
  F -->|"anything else, such as a lock timeout"| H["Traceback as before · exit 1"]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- Can a failed import leave half a file in the database? → No · the whole write is one transaction in `importer.py:56`, and the tests that end the connection after a full pass of the write find every stored row unchanged.
- Can the new line leak the password or the address? → No · `importer.py:61-64` prints a fixed text without the driver's message, and the test compares the whole of stderr with it.
- Do other database errors still look as they did? → Yes · `importer.py:59-60` raises them again, and the tests for a lock wait and an older schema pass unchanged.
- Does the API behave differently? → No · only the importer calls `is_unavailable`, and `get_engine` did not change.
- (!) Is it proven against the production database? → Not yet · the Supabase session pooler was never tried, and the test uses a stand-in pooler that sends an `XX000` error without TLS.
- (!) Can exit code 3 appear while the database is up? → In theory · an import of more than 65,535 dishes would bind too many values in one query and is expected to be reported as unavailable, but this was not reproduced and the source list holds 445 rows.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Classify an error, then handle it or raise it again

One exception class often covers failures that need different answers. The code catches the broad class, asks a small function which failure it is, handles the one it knows, and raises every other one again so that nothing is hidden.

`main()` catches SQLAlchemy's `DBAPIError` around both connections and asks `is_unavailable` in `db.py`. The function says yes in two cases: SQLAlchemy marked the connection as lost (`connection_invalidated`), or the error is an `OperationalError` without a SQLSTATE, the five-character code PostgreSQL gives its errors. A refused connection, a wrong password, and a missing database have no SQLSTATE here, while a lock timeout has `55P03` and is raised again.

### Exit codes as an interface

A command tells its caller how it ended with a number, where 0 means success. Separate numbers let a person or a script choose the next step without reading the output.

The import now has four: 0 for a finished import, 1 for invalid rows or any other error, 2 for an unreadable file or wrong arguments, and 3 for an unavailable database. `wiki/operations/commands.md` lists each with what to do.

### A stand-in server that fails on cue

Some failures of a remote service cannot be triggered on demand. A test can put a small server between the program and the real service, pass the traffic through, and send the failure at a chosen moment.

`Pooler` in `test_importer_cli.py` forwards bytes to the real test database. After one full pass of the write, the test sets `database_lost`, and the next message from the import gets a fatal `XX000` error and a closed connection.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

The owner, who runs the import in a terminal, can now tell a file to fix from a database to start.

```mermaid
flowchart LR
  subgraph Before
    A1["Invalid row"] --> B1["Problem lines · exit 1"]
    A2["Database unavailable"] --> B2["Traceback · exit 1"]
    B1 --> C1["Same exit code for both"]
    B2 --> C1
  end
  subgraph After
    D1["Invalid row"] --> E1["Problem lines · exit 1"]
    D2["Database unavailable"] --> E2["One line · exit 3"]
    E1 --> F1["Fix the file"]
    E2 --> F2["Start the database, check DATABASE_URL, run the same file again"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- A wrong password and a stopped database give the same line, because the error's fields do not tell them apart. The line therefore also says to check `DATABASE_URL`.
- The driver's own message is no longer shown for an unavailable database, which keeps the address out of the output. Someone with a mistyped host does not see which host failed.
- Exit code 1 still covers both invalid rows and other database errors, so a script that sees 1 must read the output.
- If the connection drops during the commit itself, the import exits with 3 although the write may have been saved. The line does not claim that nothing was imported, and running the same file again is safe. No test drives this case.
- The check depends on how SQLAlchemy and psycopg fill two error fields. A later version that changes them would fail the tests that run against a real server.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-24: Read the failure's own fields instead of connecting a second time to see whether the database answers, because a database that restarts in between would be reported wrongly.
- 2026-12-24: Give a wrong password and a missing database the same line and exit code 3 as a stopped database. The project owner agreed.
- 2026-12-24: Leave the long traceback of `alembic upgrade head` as it is, and only record it in the root cause report.
- 2026-12-24: End the connection after a full pass of the write in the test, so it proves that rows already sent are rolled back.
- Round 1: Catch `DBAPIError` where the plan named `OperationalError`, because a pooler can report a lost database as an `InternalError`. The missing SQLSTATE still counts only for an `OperationalError`.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A command run by a person or a script, where one kind of failure calls for a different next step than the others.
- **Where it stops.** It names the failure and does not repair it: the import neither retries nor waits, and other errors still end in a traceback.
- **To practise.** Run the import with `--no-geocode` against a closed port, then against a wrong password, and compare the line and the exit code. Then read the lock test and explain why it must not return 3.

Keywords: `SQLSTATE` · `connection_invalidated` · `exit code`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [The requirement](requirement.md)
- [The root cause report](root-cause.md)
- [The review](review.md)
