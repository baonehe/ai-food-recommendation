# Postmortem of introspection-depth

> [!QUOTE] Recorded
> Created `2026-12-23` · Updated `2026-12-23`

<!-- The record of one incident: what happened, who was hit and for how long,
     how it was found, its cause, and the actions that keep it from coming
     back. /baozi-learn postmortem writes it, blameless: it names what systems
     and steps did, never who is at fault. Times carry their zone. The
     postmortem-check script of /baozi-learn reads every bold-free field label
     and table header below, so keep them in English. Set Updated whenever this
     file changes. -->

## Summary

One small anonymous GraphQL request could stop the production backend from answering anyone, its health check included. A code review found this before any outage was recorded, and the fix reached `main` on 2026-12-23 at 02:20 (UTC+7). Whether anyone sent such a request to production is unknown, so an outage is not confirmed.

## Impact

- Started: unknown, no outage was observed or recorded
- Ended: unknown, for the same reason
- Duration: unknown for an outage. The exposure lasted at least 4 days 14 hours 37 minutes, from the first record of the live backend to the merge of the fix into `main`
- Who was hit: unknown. Every user of the web app and the Render health check were exposed, because one process serves them all
- What they saw: unknown in production. On a local backend, a request of 842 bytes took 4.151 s and a `health` request sent during it waited 3.952 s

<!-- Started and Ended as `YYYY-MM-DD HH:MM <zone>`, or ongoing. Who was hit
     names the users, clients, or systems, with a count when one is known. -->

## Timeline

All times are UTC+7. A merge time is the time of the squash commit in git.

- `2026-11-03 16:51` #1 put the GraphQL schema and graphql-core 3.3.1 on `main` (`f0b37e7`), with the slow rule on by default
- `2026-12-18 11:42` A commit recorded the backend as live on Render and answering (`b980829`). The time of the first deploy is unknown, and the exposure began no later than this
- `2026-12-23 00:45` Release 0.1.0 merged into `main` with the defect in it (`2d899d8`, #30)
- `2026-12-23 01:17` The local reproduction failed as reported: `health` waited 3.952 s (`live-before.tsv`). The review of `2026-12-22-dish-spice-level` had raised the defect earlier, at an unknown time
- `2026-12-23 01:20` The new tests failed on the code before the fix (`red.tsv`)
- `2026-12-23 01:53` The same local requests were refused, the nested ones in 0.009 s or less (`live-check.tsv`)
- `2026-12-23 02:08` The fix merged into `dev` (`5fff3d0`, #32)
- `2026-12-23 02:20` The fix merged into `main` (`3e28f81`, #33). The time Render deployed it is unknown
- `2026-12-23 11:35` Limits on the cost of ordinary requests merged into `main` (`0b9c12c`, #35), which closed the same effect by other queries

## Detection

- Found by: the code review of another task, `2026-12-22-dish-spice-level`, in its round 3, by reading the library source. No alert or user report is recorded
- Time to detect: unknown, because neither the start of an outage nor the time of the finding is recorded
- What should have caught it sooner: a test with the first GraphQL endpoint that sends costly queries to the real app and limits their time. `test_introspection.py` and `test_graphql_request_cost.py` now do this. Before them, `test_event_loop.py` covered a slow resolver only

## Root cause

A default validation rule of graphql-core doubled its work at each level of nested fragments, on the event loop of the only backend process. [The root cause report](root-cause.md) holds the proof and the other paths to the same effect.

## Resolution

This task's fix refuses introspection unless `GRAPHQL_INTROSPECTION` is `on`, and removes the slow rule when it is not. It merged as #32 into `dev` and #33 into `main`. A second task then bounded ordinary requests in #35.

No record shows a check of either fix in production, so the end of the exposure there is unconfirmed. Steps done by hand in production: unknown.

## What went well

- The review read the library source, and found a defect that every test passed
- The defect was reproduced on a local backend only, and no blocking request was sent to production by this task
- The fix sits on the schema, so it covers POST, GET, and WebSocket
- The path from the failing reproduction to the merge into `main` took 63 minutes

## What went poorly

- The defect was on `main` from the first GraphQL commit, and passed every gate up to release 0.1.0
- The project has no alert and no uptime monitor, so an outage from this defect could have passed unseen
- The first fix left ordinary queries able to block the backend, until #35 merged 9 hours 15 minutes later
- No record shows that the Render variable, the deployed commit, or the refusal was checked after the merge
- `wiki/SCOPE.md` still says that no deployment exists, and names nobody to watch a release and no trigger for a rollback

## Follow-up actions

| Action | Owner | Due | Tracked in |
| --- | --- | --- | --- |
| Confirm that the fix protects production | project owner | 2026-12-31 | `/baozi-task "confirm in production that introspection is refused and health answers"` |
| Alert when `{ health }` in production stops answering | project owner | 2026-12-31 | `/baozi-task "alert when the production health query stops answering"` |
| Record the release path, its watcher, and the rollback trigger | project owner | 2026-12-31 | `/baozi-task "record the release path, watcher, and rollback trigger in wiki/SCOPE.md"` |

The first action has three checks:

- The Render dashboard does not set `GRAPHQL_INTROSPECTION`
- The deployed commit holds #33 and #35
- `{ health }` answers `ok`, and the small query `{ __schema { queryType { name } } }` is refused with `BAD_REQUEST`. Never send a blocking request there

<!-- One row per action. Owner is a person or a team, Due a date as
     YYYY-MM-DD, and Tracked in the /baozi-task request, task, or issue that
     holds it. -->

## Related

- [Root cause report](root-cause.md)
- [Summary](summary.md)
- [Review](review.md)
- [Summary of graphql-request-cost](../2026-12-23-graphql-request-cost/summary.md)
- [Release 0.1.0](../../releases/0.1.0.md)
- [Observability](../../operations/observability.md)
