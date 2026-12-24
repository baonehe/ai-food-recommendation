# Review brief of importer-large-file

> [!NOTE] Draft
> Created `2026-12-25` · Updated `2026-12-25` · Round `1`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

The number of restaurants or dishes in a file no longer makes the import fail, and the import says `database unavailable` with exit code 3 only when the connection never opened or was lost.

```mermaid
flowchart TD
  A["importer.main reads the file"] --> B["write_catalog adds or updates each row"]
  B --> C["Two hide statements, each with all ids in one array parameter"]
  C --> D{"Database error?"}
  D -->|no| E["Commit, print the counts, exit 0"]
  D -->|yes| F{"is_unavailable: connection lost, or no statement and no SQLSTATE?"}
  F -->|yes| G["One line: database unavailable, exit 3"]
  F -->|no| H["Traceback, exit 1"]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Has this exact code imported a file of 65,536 dishes? → Not yet · Both logged drives ran before the fix and failed, the success in 44.9 s used the array parameter patched in memory, and `test-report.md` leaves AC1 unticked.
- (!) Could a real outage now end in a traceback? → Possibly · A closed port, an unknown host, a wrong password, a missing database, and a session the server ended all still count as unavailable, but a network that drops without closing the connection was not measured.
- Can a failed import leave half a file stored? → No · `importer.main` still runs `write_catalog` in one `engine.begin()` transaction, and the refused-query test compares every stored row before and after.
- Are rows missing from a new file still hidden? → Yes · Both hide statements keep their other conditions, and the unchanged test that hides rows and brings them back passes.
- Does the API behave differently? → No · `read_database` in `schema.py` catches errors itself, and `importer.py` is the only caller of `is_unavailable`.
- Would a new query that grows with the file be caught? → Inside `write_catalog` · The new test compares the largest parameter count of a small file with 50 dishes and with 50 restaurants, and fails if either is larger.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### One array parameter in place of a list

A statement sends its values apart from its text, as parameters. A `NOT IN` list built from a Python list uses one parameter for each item, so the statement grows with the data. PostgreSQL also accepts a whole array as one parameter, and `id != ALL(array)` is true when the id equals none of its items.

The new helper `_not_among` in `catalog.py` returns `column != all_(literal(ids, ARRAY(BigInteger)))`, and the hide statements for restaurants and dishes both use it. The client library refuses more than 65,535 parameters. With 65,535 ids, `not_in` was refused and the array ran in 0.09 s. An empty array hides every row, as `not_in` did.

### Telling a refused query from a lost connection

SQLAlchemy wraps a database error and keeps the statement that was running. A SQLSTATE is the code the PostgreSQL server gives an error. An error with neither came from outside a statement and without an answer from the server, as when a connection cannot open.

`is_unavailable` in `db.py` used to accept any `OperationalError` with no SQLSTATE. It now also needs `error.statement is None`, so a query the client library refuses is no longer taken for an outage. The SQLSTATE check stays, because an error during the commit has no statement either. A connection lost during a statement is still recognised by `connection_invalidated`.

### Counting parameters in a test

SQLAlchemy can call a function before it sends each statement, through the `before_cursor_execute` event. A test can use it to look at what is sent, without a file large enough to reach the limit.

`test_a_larger_file_sends_no_larger_statement` records the most parameters in one statement for one restaurant with one dish, then for 50 dishes and for 50 restaurants. Both cases failed on the base commit. The test never reaches the 65,535 limit itself.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

The owner who imports a very large file gets it stored, where before they were sent to check a database that was working.

```mermaid
flowchart LR
  subgraph Before
    A1["Import 65,535 or more dishes"] --> A2["Client library refuses the hide statement"]
    A2 --> A3["database unavailable, exit 3"]
    A3 --> A4["Owner checks a healthy database and runs it again"]
    A4 --> A1
  end
  subgraph After
    B1["Import 65,535 or more dishes"] --> B2["Hide statement sends one array"]
    B2 --> B3["Counts, exit 0, whole file stored"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- A refused query, such as one added later with too many parameters, ends in a long traceback and exit code 1. A shorter message for other database errors is out of scope.
- One value still grows with the file. With 1,048,575 ids, the most rows an `.xlsx` sheet holds under its header, the hide statement took 1.29 s of its 5 s limit, and no whole file of that size was imported.
- The import is no faster. A file of 65,536 dishes still takes about 45 s.
- The API keeps the same weakness in `read_database`, which reports any `OperationalError` as `DATABASE_UNAVAILABLE`. No query it runs today reaches the parameter limit.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-25: Fix both the import and the message, because a right message alone would leave a large file impossible to import.
- 2026-12-25: Fix the restaurants' hide statement in the same task, and only record the API's error mapping.
- 2026-12-25: Send one array parameter, not a temporary table, because the array stays inside the 5 s limit for the largest sheet and adds no table to create, fill, and drop.
- 2026-12-25: Let the size test accept a smaller count (`<=`), where AC2 says the same number, because a smaller count cannot stop an import.
- 2026-12-25: Run the size test as two cases, 50 dishes and 50 restaurants, so each hide statement fails on its own.
- 2026-12-25: Add the rule on lists in a SQL statement to `wiki/CONVENTIONS.md`, so a reviewer rejects one parameter per item.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** Use one array parameter when a statement filters by a list whose length depends on the data, as `_not_among` does.
- **Where it stops.** It removes the limit on the number of parameters, not the time or memory a long list takes, so the 5 s limit on each statement still applies.
- **To practise.** Replace `_not_among` with `not_in` for the dishes only, run `test_a_larger_file_sends_no_larger_statement`, and see that only the case with 50 dishes fails.

Keywords: `ARRAY parameter` · `!= ALL` · `SQLSTATE`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [The review](review.md)
- [The requirement](requirement.md)
- [The plan](plan.md)
- [The root cause report](root-cause.md)
- [The test report](test-report.md)
