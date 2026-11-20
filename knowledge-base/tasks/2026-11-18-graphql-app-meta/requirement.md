# graphql-app-meta

> [!SUCCESS] Agreed
> Created `2026-11-18` · Updated `2026-11-18` · Kind `feature` · Risk ``

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, set by `task-approve.sh`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /baozi-task picked, such as feature, fix, or refactor.
     /baozi-plan copies it into plan.md. -->

<!-- To pause this task, add a line here that starts with "On hold:" and gives
     the reason. task-list.sh then reports it as on-hold. Delete the line to
     resume. -->

<!-- A task that must wait for other task summaries has one line:
     Blocked by: <task-name>, <task-name>
     task-list.sh keeps it blocked until every named task has summary.md.
     Keep this as text when syncing to Plane. -->

<!-- A task started from a bug in Plane has a line here that starts with
     "Source:" and gives the identifier, such as AIPER-12. Write it as a line
     of its own with nothing after the identifier, because intake-check.sh
     finds the task by that whole line. -->

## What the client asked for

add a GraphQL field appMeta(key: String!) to the backend that returns the value of the app_meta row with that key, or null when no row has it. Reject a key that is not 1 to 64 lowercase letters, digits, or underscores with a BAD_REQUEST error, before any database read. With tests.

## What this actually means

`Query` in `apps/backend/app/graphql/schema.py` gets a new field `appMeta(key: String!): String`. It returns the `value` of the `app_meta` row whose `key` equals the argument, and `null` when no row has that key. Any row of `app_meta` is readable, with no allowlist. Today the table holds one row, `schema_version`, written by `apps/backend/alembic/versions/0001_create_app_meta.py`.

The key is valid when the whole string matches 1 to 64 characters from ASCII `a` to `z`, `0` to `9`, and `_`. Any other key, including the empty string, an uppercase letter, a non-ASCII digit, a space, or a trailing newline, gets an error with code `BAD_REQUEST` in `errors[].extensions.code`, `data.appMeta` `null`, and a message that does not repeat the key. The check runs before the resolver opens a database connection, so an invalid key answers `BAD_REQUEST` even when the database is down.

When the database refuses the connection or a lock times out the query, the field answers `DATABASE_UNAVAILABLE`, as `appInfo` does. The read goes through the repository `app.repositories.app_meta.get_value`, which already exists. The tests run against the real Postgres database of the backend suite, in a new file under `apps/backend/tests/`.

## Acceptance criteria

- [ ] `POST /graphql` with `{ appMeta(key: "schema_version") }` returns HTTP 200 with no `errors`, and `data.appMeta` equals the `value` of the `schema_version` row in `app_meta`.
- [ ] `POST /graphql` with `{ appMeta(key: "no_such_key") }` returns no `errors` and `data.appMeta` `null`.
- [ ] A key of 64 characters from `a` to `z`, `0` to `9`, and `_` passes the check and returns `null` when no row has it.
- [ ] Each of these keys returns `data.appMeta` `null` and `errors[].extensions.code` equal to `["BAD_REQUEST"]`: `""`, a 65-character key, `"Schema_version"`, `"schema-version"`, `"schema version"`, `"schema_version\n"`, and `"١"`, the Arabic-Indic digit one.
- [ ] No `BAD_REQUEST` response for an invalid key contains the key it was sent.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, an invalid key still returns `BAD_REQUEST`, which shows the check ran before any database read.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, `{ appMeta(key: "schema_version") }` returns `errors[].extensions.code` equal to `["DATABASE_UNAVAILABLE"]`, and the response holds no password or host from the URL.
- [ ] The whole backend suite passes, and `ruff check`, `ruff format --check`, and `mypy app` exit 0.
- [ ] `git diff --name-only` against the commit this task starts from lists only paths under `apps/backend/`, this task's folder, and `knowledge-base/tasks/README.md`.

## Out of scope

- Any frontend change: no query in `apps/frontend/`, and no GraphQL Code Generator rerun.
- Writing, updating, or deleting an `app_meta` row through GraphQL, and any new row or Alembic migration.
- An allowlist of readable keys, authentication, or rate limiting on `appMeta`.
- Any change to `appInfo` or another field of `Query`.
- `knowledge-base/` pages outside this task's folder. `/baozi-handover` may propose a patch.

## Open questions

None.

## Questions asked

- Q1: When the database is unreachable or a lock times out the read, which error does `appMeta` answer? Answer: `DATABASE_UNAVAILABLE`, as `appInfo` does at `apps/backend/app/graphql/schema.py:53-60`.
- Q2: May any row of `app_meta` be read through `appMeta`, with no allowlist? Answer: yes, as the request says. Today the table holds only `schema_version`, and a later row that holds a secret would be public, which the user accepts.
- Q3: How strict is the key check? Answer: the whole string must match, ASCII only, with no trailing newline, and the error message does not repeat the key.
- Q4: Does the frontend use `appMeta` in this task? Answer: no. Backend only, with no frontend query and no codegen rerun.
- Q5: How do the tests reach the data, and how do they show the check runs before any database read? Answer: a new test file runs against the real Postgres of the backend suite, reads the existing `schema_version` row for a hit and a missing key for `null`, and sends an invalid key with an unreachable `DATABASE_URL` to show `BAD_REQUEST` and not `DATABASE_UNAVAILABLE`.
- Q6: Who asked, for what, and is there a deadline or constraint? Answer: the project owner, to read `app_meta` values over GraphQL. Only files under `apps/backend` change. No deadline.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry from FastAPI, with resolvers in `apps/backend/app/graphql/`, and a new field on `Query` is consistent with it. `knowledge-base/CONVENTIONS.md` requires a code in `errors[].extensions.code` for every error and no raw exception message for the user, which `BAD_REQUEST` and `DATABASE_UNAVAILABLE` meet. `DECLINED.md` does not exist.
