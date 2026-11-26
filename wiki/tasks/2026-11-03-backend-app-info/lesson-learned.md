# Lesson learned from 2026-11-03-backend-app-info

> [!QUOTE] Recorded
> Created `2026-11-03` · Updated `2026-11-03`

<!-- Status: Recorded once written. This artifact ends the task and is not
     revisited. Set Updated only if you come back and correct it. -->

## What I did not know at the start

- The requirement named one failure, an unreachable database, but `knowledge-base/CONVENTIONS.md:47` promises a code on every error and no raw exception text. The plan mapped one exception type, so a missing `schema_version` row answered `{"message":"schema_version"}` and a missing table answered with the SQL statement. Review round 1 raised it as a 🔴 finding in the convention domain.
- The official `postgres` image may report healthy over the unix socket before TCP is open, because its first-run init server listens on the socket only. The doubt review raised this from knowledge of the image. I did not reproduce the failure, and I only confirmed that the fixed health check (`pg_isready -h 127.0.0.1`) starts cleanly from empty volumes.
- The `ghcr.io/astral-sh/uv` tag for the local uv version 0.12.23 does not exist. The floating `python3.12-bookworm-slim` tag held uv 0.9.30, and `docker manifest inspect` showed that the pinned tag exists.
- `scope-check.sh` and `test-gate.sh` count a generated review page and an untracked Plane config as changes. `/b-ship` stopped twice on them, and each stop cost a rerun of the tests.

## What I would do differently

- Check each recorded rule that the requirement cites under "Recorded rules checked" against every path the code takes, and write one failing test per path before the resolver. The error-code rule, the missing-row test, and the query timeout were all findable that way, and they reached review as three 🔴 findings.
- Record the test command in `operations/commands.md` during the first task that has a test. `/b-ship` stopped because the task that records it, `2026-11-03-operations-commands`, sits behind the task being shipped.
- Add `docs/review/` and `.claude/plane.yml` to `.gitignore` before the first `/b-review`, so the scope check and the test gate do not flag them.

## The technique this task used

Fault injection against a real Postgres, inside test-driven development. Each failure the resolver must survive was reproduced with real code and no mock. A closed port stands for an unreachable database, `pg_terminate_backend` for a dropped pooled connection, `LOCK TABLE app_meta IN ACCESS EXCLUSIVE MODE` for a lock, and a monkeypatched key or table for a missing row or table. Every test ran red first. A test that hangs on red, such as the lock test, ran under `timeout 20` inside the container, and a query of `pg_stat_activity` confirmed that no lock stayed behind.

The second technique was adversarial review with the artifact and the contract only, from `doubt-driven-development`. It returned 13 findings, and 4 were fixed before the item was ticked: the health check, the empty `FRONTEND_ORIGIN`, `pool_pre_ping`, and the published ports.

## Findings by domain
<!-- The rows review-counts.sh prints, one per domain the review ran,
     tab-separated: <domain><TAB><count of 🔴>, false positives left out.
     A domain with 0 is recorded deliberately. It is evidence the
     domain was reviewed and came back clean. -->
<!-- growth:begin -->
accessibility 0
agent-config 0
api 0
comments 0
convention 1
correctness 1
data 0
design 0
performance 1
requirement 0
security 0
<!-- growth:end -->

## Reusable standard?

Yes, for three pages. All are proposals, and the developer decides.

- `/b-knowledge conventions` to extend the heading "Where an internal error becomes a response". The existing text says "The GraphQL endpoint turns every error into an entry in `errors`, with its code in `errors[].extensions.code`. A raw exception message never reaches the user." The proposed addition is that this covers an exception no resolver maps and an invalid query, that the codes in use are `DATABASE_UNAVAILABLE`, `INTERNAL_ERROR`, and `BAD_REQUEST`, and that an HTTP error written before the schema runs is not covered yet.
- `/b-knowledge api common error-codes` to record the three codes and what each one means.
- `/b-knowledge operations` to record how to start the app (`docker compose up`, port 8000) and the six variables of `.env.example`.
