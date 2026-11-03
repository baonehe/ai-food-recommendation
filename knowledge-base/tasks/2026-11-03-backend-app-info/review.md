# Review of 2026-11-03-backend-app-info

> [!SUCCESS] Cleared
> Created `2026-11-03` · Updated `2026-11-03` · Skills `accessibility · agent-config · api · comments · convention · correctness · data · design · performance · requirement · security` · Reviewer `bao-reviewer` · Round `2` · Commit `f5576c296c90688b407053c3c96cc7326511252f`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, bao-reviewer when
     /b-review dispatched it. Only a task:n-a review says none.
     Round counts the /b-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran, the point the next round diffs from. -->

## 🔴 Blocking
<!-- Must be fixed before /b-ship. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security) file:line: finding`. Tick to
     `- [x] (security) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     skill that raised the finding, and /b-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

- [x] (convention) apps/backend/app/graphql/schema.py:43: the resolver maps only `OperationalError` to a code, which breaks `knowledge-base/CONVENTIONS.md:47` ("The GraphQL endpoint turns every error into an entry in `errors`, with its code in `errors[].extensions.code`. A raw exception message never reaches the user."). The `LookupError` from `apps/backend/app/services/app_info.py:9` and every other SQLAlchemy error pass through with their own text, so a database with no `schema_version` row answers `{"message":"schema_version"}`, and a database where the migration has not run answers with the SQL statement and its bound parameters in `errors[0].message`, both with no `extensions.code`. A probe in the running `backend` container returned both responses. The security domain raises the same lines, because the error response leaks a query, and so does the requirement domain, because `requirement.md:57` says "This slice follows it". `progress.md:54` lists this under Noticed. It is raised here because it breaks a recorded standard. · fixed in round 2
- [x] (correctness) apps/backend/app/services/app_info.py:8: the `value is None` branch has no test, which breaks `knowledge-base/TESTING.md:34` ("Each new behavior has at least one test", Blocks yes), so the missing-row path ships with the raw `schema_version` message of the finding above and no test in `apps/backend/tests/test_app_info.py` fails on it. · fixed in round 2
- [x] (performance) apps/backend/app/db.py:15: the engine sets only `connect_timeout`, and no statement or lock timeout bounds a query once the connection exists, so a lookup that waits on a lock on `app_meta` or on a half-open connection never returns. The resolver runs synchronously on the event loop (`progress.md:55`), so every other request to the backend waits with it. Load assumed is `SCOPE.md:23`, a few concurrent users and one backend process. · fixed in round 2

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (convention) apps/backend/app/graphql/schema.py:46: `from None` drops the `OperationalError`, and nothing logs it first. A probe showed the log holds only `GraphQLError: Database unavailable`, so an operator cannot tell a refused connection from a failed login or an unknown host.
- [ ] (requirement) docker-compose.yml:31: `requirement.md:28` says "The backend port defaults to 8000 and Postgres to 5432". The defaults live only in `.env.example`. `${BACKEND_PORT}` and `${POSTGRES_PORT}` (line 9) have no `:-` fallback, unlike `FRONTEND_ORIGIN` on line 27, so a `.env` without either variable publishes the service on a random host port.
- [ ] (requirement) apps/backend/app/main.py:16: `GraphQLRouter(schema)` keeps Strawberry's default GraphiQL page, and a probe got status 200 from GET `/graphql`. `requirement.md:27` names only "A POST to `http://localhost:8000/graphql`", and no criterion asks for an in-browser IDE. Line 13 also allows GET through CORS.
- [ ] (correctness) apps/backend/app/main.py:12: the `or "http://localhost:3000"` fallback has no test. `apps/backend/tests/test_app_info.py:127` computes its expected origin with the same expression, and Compose always sets `FRONTEND_ORIGIN` (`docker-compose.yml:27`), so the fallback never runs under the suite. The default from `requirement.md:32` is written twice, here and in `docker-compose.yml:27`.
- [ ] (correctness) apps/backend/pyproject.toml:32: the change creates the Ruff and mypy config and the migrations folder, while `knowledge-base/CONVENTIONS.md:7` still says "The repository has no formatter or linter config on 2026-11-03, and nothing runs one" and `knowledge-base/CONVENTIONS.md:65` calls `apps/backend/alembic/versions/` "planned and not created yet". `knowledge-base/ARCHITECTURE.md:23` ("No folder exists yet") and `knowledge-base/TESTING.md:7` ("No test exists yet") are stale too. Discoveries in `progress.md` is empty, and no planned task's scope lists these pages. The design domain raises the same pages, because a doc no longer matches the code. `knowledge-base/TESTING.md:36` makes documentation updates non-blocking. `/b-knowledge conventions` would fix it.
- [ ] (correctness) apps/backend/alembic/env.py:21: `engine.dispose()` runs only when the migration succeeds, and `apps/backend/tests/test_app_info.py:97` and `apps/backend/tests/test_app_info.py:115` have the same shape for their `admin` engines. The process or test session ends right after, so no failure follows today.
- [ ] (convention) apps/backend/app/graphql/schema.py:13: `CodedErrors` reaches only errors raised while the schema runs. A POST with no `query` field gets status 400 and the plain text "No GraphQL query found in the request", and a body that is not JSON gets status 400 and "Unable to parse request body as JSON". Strawberry's HTTP view writes both before the schema runs, with no `errors` entry and no `extensions.code`, and a probe against the running backend returned both. `knowledge-base/CONVENTIONS.md:47` says "every error". It is 🟡 because both texts are fixed Strawberry strings, not exception messages, and no client in this change sends such a body.
- [ ] (correctness) apps/backend/app/db.py:18: each of the two new server timeouts is untested on its own. The lock test still passes with `statement_timeout` removed, because `lock_timeout` ends the wait at 2 seconds, and it still passes with `lock_timeout` removed, because `statement_timeout` then ends it at 5 seconds. A request through `get_engine()` that runs `select pg_sleep(6)` would fail when `statement_timeout` goes. It is 🟡 because the lock test covers the one query this change runs.

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /b-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- `api/common/authentication.md` (api, security) → `/b-knowledge api common authentication`
- `api/common/authorization.md` (api, security) → `/b-knowledge api common authorization`
- `api/common/conventions.md` (api) → `/b-knowledge api common conventions`
- `api/common/error-codes.md` (api) → `/b-knowledge api common error-codes`
- `domain/` (correctness) → `/b-knowledge domain`
- `modules/` (design) → `/b-knowledge modules`
- `operations/commands.md` records `check: none`, so no lint check is named and no finding cites one. `2026-11-03-operations-commands` fills it → `/b-knowledge operations`

## Notes

HEAD is still `f5576c2`, the Commit Round 1 recorded, because the whole change is uncommitted. The delta diff therefore covers every file of the change. New findings come from the files changed since Round 1, which are `app/graphql/schema.py`, `app/db.py`, and `tests/test_app_info.py`.

Round 1's three 🔴 findings were re-read against the code. `CodedErrors` gives `INTERNAL_ERROR` and the message "Internal error" to every error an exception caused, and Strawberry's `Schema._process_errors` logs the original error before the extension masks it. Probes against the running backend returned `BAD_REQUEST` for a syntax error and for a mutation. The missing-row and missing-table tests assert the code and the absence of the key, the table name, and SQL. The lock test ends as `DATABASE_UNAVAILABLE`, because `psycopg` raises `LockNotAvailable` and `QueryCanceled` as subclasses of `OperationalError`.

`INTERNAL_ERROR` and `BAD_REQUEST` are new codes beside `DATABASE_UNAVAILABLE`. `api/common/error-codes.md` does not exist, so the api domain ran in degraded mode and found the three codes consistent within the diff. `/b-knowledge api common error-codes` would record them.

The accessibility domain was selected only by `docs/review/2026-11-03-backend-app-info.html`, and the agent-config domain only by `.claude/plane.yml`. Neither file is part of the change, and neither domain raised anything. `scope-check.sh` exits 1 on those two files alone. None of the decisions under Decisions made without asking in `progress.md` is disputed.

Comments: 0 read, 0 decision, 0 code, 0 contract. The 7 lines `comment-check.sh --list` printed are all in `.claude/plane.yml`, and `comment-check.sh` without `--list` printed nothing.
