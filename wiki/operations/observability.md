# Observability

Created: 2026-12-23 · Updated: 2026-12-23

<!-- wiki:unfilled -->

> [!SUMMARY]
> The backend writes plain text lines to the log of its Render service. One counter, `databaseCheckFailures`, is read by hand. There is no log tool, metrics backend, dashboard, or alert.

## Where the logs go, and how to search them

    tool and URL: the log of the Render service baozi-food-api, in the Render dashboard
    a query for one request: none, no line carries a request id
    a query for failed database checks: database.unreachable
    kept for: not recorded

<!-- unknown: how long Render keeps this log, and the URL of the service's log page. The project owner can read both in the Render dashboard, since retention may depend on the plan of the account. -->

- **One request:** the backend writes the errors of a request before its access line, but lines of requests that run at the same time can mix. Search for the error text, then read the lines around it.
- **Local:** `docker compose logs backend` shows the same kinds of line.
- **Frontend:** the code in `apps/frontend/src` writes no log line and has no error tracker. An error in a visitor's browser reaches nobody.
- **Import script:** it prints to the terminal of the person who runs it, and nowhere else.

Structured logs are planned for milestone M8. Until then, a new line follows the shape in the next section.

Source: `docs/deploy.md`, `render.yaml`, `docs/roadmap.md`, `apps/backend/app/importer.py`

## The fields every log line carries, and what never goes in one

No field is common to every line. The backend sets up no logging of its own, so each kind of line has its own shape:

| Line | Example | Level shown | Written by |
| --- | --- | --- | --- |
| Access | `INFO:     203.0.113.7:0 - "GET /graphql?query=%7Bhealth%7D HTTP/1.1" 200 OK` | Yes | Uvicorn |
| Failed database check | `database.unreachable error_class=OperationalError` | No | `apps/backend/app/services/database_status.py` |
| GraphQL error | `Invalid id`, often followed by a traceback of many lines | No | `ShortErrorLog` in `apps/backend/app/graphql/schema.py` |

- No line holds a time or a request id. Any time shown comes from the log viewer.
- A GraphQL error still answers HTTP 200, so the status in the access line does not show that a query failed.
- Python drops the backend's own lines below `WARNING`, because nothing sets a lower level.
- The first line of a GraphQL error is cut at 300 characters. Its traceback is not.

**Shape of a new line:** `<subject>.<event> key=value`, as in `database.unreachable error_class=<Class>`. Log the class of an exception, never its message, which can hold the connection string.

**What never goes in a line:** the table under "Which fields must never appear in a log line" in [Conventions](../CONVENTIONS.md) is the list. Two paths can put a caller's data in the log without any logging code:

- The access line holds the caller's IP address and the whole URL, so a query sent by GET is logged in full. Send anything about a user by POST.
- The message of a refused query can repeat the value the caller sent, also when it came as a variable. Before a field takes a location, chat text, or another personal value, check what its validation errors log.

Source: `apps/backend/app/graphql/schema.py`, `apps/backend/app/services/database_status.py`, `apps/backend/Dockerfile`. The access and GraphQL error lines were seen on the local backend on 2026-12-23.

## Where the metrics go, and the dashboards

None. The project has no metrics backend and no dashboard. It has one metric, which lives in the memory of the backend process:

| Metric | Type | Read it with | Meaning |
| --- | --- | --- | --- |
| `databaseCheckFailures { count since }` | Counter, no labels | The `curl` command under "Failed database checks" in `docs/deploy.md`, with no token | Database checks that failed since `since`, when this process started counting |

- A count of 0 can also mean that no check ran, because no check runs on a schedule.
- A restart resets it, also when Render stops the idle service. Each process keeps its own count, so the number is right only while the backend runs as one process.

**A new metric** follows the same pattern until something collects metrics:

- A field on the GraphQL `Query` type, in camelCase, named after what it counts, that returns `count` and `since`
- The count goes up in the same branch that writes the log line, so the two agree
- It needs a token, unless its spec makes it a public exception as this one did
- No metrics library, since nothing would collect from it

Source: `apps/backend/app/services/database_status.py`, `apps/backend/app/graphql/schema.py`, `docs/deploy.md`, [database-check-metric](../specs/database-check-metric.md)

## The health checks

| Check | What it calls | Touches the database | Read by |
| --- | --- | --- | --- |
| `{ health }` | `GET /graphql?query=%7Bhealth%7D`, which always answers `ok` | No | Render, as `healthCheckPath` |
| `{ databaseReachable }` | `select 1`, `false` after 8 seconds or on any failure | Yes | The footer of an open page, about once a minute |
| `{ health appInfo { dbSchemaVersion } }` | The schema version row | Yes | A person, after a deploy |
| Compose health checks | `pg_isready` for `db`, a TCP connection for `backend` and `frontend` | `db` only | Docker Compose, and CI through `docker compose up -d --wait` |

Render's check stays green while the database is down. Keep it that way: a check that needed the database would make Render treat a database outage as a broken backend. No uptime monitor calls any of these.

Source: `render.yaml`, `docker-compose.yml`, `.github/workflows/ci.yml`, `docs/deploy.md`, `apps/frontend/src/app/database-status-footer.tsx`

## The alerts, who they page, and where the runbooks are

None. The repository defines no alert, and the project has no on-call, as [Conventions](../CONVENTIONS.md) records. The project owner learns of a problem by reading the footer, the count, or the log. The repository does not record whether the Render, Vercel, or Supabase accounts send emails of their own.

There is no runbook folder. The steps for a failed database check are under "Failed database checks" in `docs/deploy.md`, and a new runbook goes in that file until the first alert exists.

Source: `wiki/CONVENTIONS.md`, `docs/deploy.md`

## Related

- [Commands](commands.md)
- [Conventions](../CONVENTIONS.md)
- [database-check-metric spec](../specs/database-check-metric.md)
- [health-status spec](../specs/health-status.md)
