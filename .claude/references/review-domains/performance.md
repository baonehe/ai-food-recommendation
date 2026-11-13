---
name: performance
triggers: /api/ repositor /services/ /components/
content: fetch\(|axios|requests\.|http\.get|httpclient|urlopen|\.query\(|\.execute\(|(^|[^a-z_<])select[[:space:]]|\.find\(|\.where\(|\.objects\.
knowledge-refs: TESTING.md SCOPE.md
---

# Performance

## Blocking 🔴

- Is there an I/O call inside a loop, such as a database, HTTP, or filesystem call?
- Is an unbounded result set loaded into memory?
- Does a request-path operation have no timeout?
- Does the change claim a performance win with no before/after measurement taken under the same conditions?
- Does a "win" come from skipping work the product needed, such as a dropped validation, a cache serving stale data, or a removed await that the result depended on? Correctness gates the metric; a faster wrong answer is a regression, not a win.
- Does the change break at the load `SCOPE.md` records under Expected load? Examples are a check-then-write race when several processes run, and state kept in one process that the load needs shared.

## Should fix 🟡

- Does a list grow with the data while the code assumes it stays small?
- Is the same value computed or fetched repeatedly within one request?
- Does this exceed a target recorded in `TESTING.md`?
- Is latency reported as an average rather than a percentile (p95/p99)?
- Is a metric labeled with an unbounded value (user ID, raw URL, error message text) instead of a small fixed set (route template, status class)?
- Does a new alert fire on an internal cause (CPU, one pod restart) instead of a symptom the user feels (error rate, latency)? Would the response to it be "ignore it, it self-heals"?
- Does the change bundle several optimizations into one measurement, so no single one can be credited for the result?
- Did the review name the load it assumed? When `SCOPE.md` has no Expected load, say the load is unrecorded and name `/baozi-knowledge scope`, the command that fills it.

## Suggestion 🟢

- Would batching or a single joined query replace several round trips?
- Is work done eagerly that could be deferred?
- If a claimed optimization didn't clearly beat the baseline, was it reverted rather than kept as "neutral"?
- Does a new alert lack a runbook link, or a threshold that traces back to an SLO or historical data rather than a guess?
- For a non-trivial performance change, is there any record (PR description, `PERF.md`) of what was tried and whether it was kept or reverted, so the next person doesn't retry a dead idea?
