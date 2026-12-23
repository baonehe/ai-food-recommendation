# Root cause of graphql-request-cost

> [!QUOTE] Recorded
> Created `2026-12-23` · Updated `2026-12-23`

## 2026-12-23

### Root cause

`RequestLimit` (`apps/backend/app/graphql/schema.py:72`) counts only aliases and fields. The cost of a query also multiplies with nesting levels, pairs of fields or spreads, the size of argument values, the nodes each error names, and the length of the text. Nothing bounds those.

- **Comparing.** `OverlappingFieldsCanBeMergedRule` compares the same fields again at every `... { }` level. Its own budget is 250,000 comparisons, and the reported request uses 242,552.
- **Logging.** The conflict errors of that request name 480,400 nodes. Strawberry logs `str(error)`, which splits the whole query text again for every node (`graphql/language/print_location.py:60`).
- **Building errors.** Each error computes a line and a column per node, and `CodedErrors.anonymise_error` (`schema.py:57`) does it a second time.

Proof: `schema.execute` in process, with a timer around each phase, piped to `docker compose exec -T backend … python -`. Times are in seconds.

| Request | Total | Validation | Error log | Masking |
| --- | --- | --- | --- | --- |
| 98 conflicts in 99 levels, 2,445 bytes | 30.1 | 2.3 | 26.6 | 0.9 |
| 98 conflicts after 62,400 line breaks | 32.9 | 3.6 | 26.6 | 2.7 |
| 334 unknown spreads in 99 levels, 3,357 bytes | 3.6 | 3.5 | 0.01 | 0 |
| 100 fields of 100 arguments, 60 KB | 5.3 | 4.4 | 0.10 | 0 |

Over HTTP on a temporary backend, the reported request took 31.312 s and a `health` request waited 31.088 s: `live/request-cost-failure-1.log`.

### What the fix sets running

- A refused request still goes through the error log, masking, and the JSON reply, so those need a bound too.
- An accepted request goes on to execution. 100 aliases of `health`, 100 equal `health` fields, and the standard schema query each took 0.03 s or less under the proposed limits.
- The largest schema query graphql-js can build has 75 fields, 8 spreads, 6 arguments, 191 tokens, and depth 10. The app's own queries need at most 23 tokens.

| Recorded rule | Held by |
| --- | --- |
| Slow work must not stop other requests: `docs/architecture/backend.md:435`, added by `e9105bb` | `test_event_loop.py:15`, for a slow resolver only |
| The cost of a query document must be bounded: `docs/architecture/backend.md:451`, added by `5fff3d0` | `test_introspection.py`, for introspection only |
| The three open gaps close before `dev` goes to `main`: `docs/architecture/backend.md:457-463`, added by `52b351f` | Nothing |
| The API entry point checks the size of input: `docs/architecture/README.md:305`, added by `e9105bb` | Nothing |

### Same cause elsewhere

- apps/backend/app/main.py:20: the conflict query sent by GET at 9 levels holds `health` for 2.5 s · Verified: run
- apps/backend/app/main.py:20: the same query over the `graphql-transport-ws` WebSocket protocol holds `health` for 2.5 s · Verified: run
- apps/backend/app/main.py:20: a POST body has no size limit, and a 20 MB comment holds `health` for 3.1 s · Verified: run
- apps/backend/app/main.py:20: a WebSocket message may be 16 MB, and one of 15 MB holds `health` for 1.2 s · Verified: run
- apps/backend/app/graphql/schema.py:72: 400 operations over 400 spreads, 23 KB, take 2.9 s · Verified: run
- apps/backend/app/graphql/schema.py:72: one list argument of 1 MB takes 12.2 s · Verified: run
- `main`, apps/backend/app/graphql/schema.py: it has no limit on fields or aliases and none on introspection · Verified: read

There is one schema (`schema.py:192`) and one router (`main.py:20`).

### Fix at the root

Bound every factor in one place on the schema, and the size in front of it. The limits recorded earlier, 5,000 comparisons and 1,000 tokens, still leave 36.7 s for a query padded with line breaks to 64 KB.

`live/measure.py` compared sets of limits in process, on queries padded to 64 KB. Every set has 5,000 comparisons, 1,000 tokens, no locations, and a short log.

| What the limit of 100 counts | Slowest request found |
| --- | --- |
| Fields and spreads apart, with a depth of 15 | 1.022 s |
| Fields, spreads, and inline fragments together | 1.083 s |
| The same, and the parts of list and object values | 0.814 s |
| The same, with 500 tokens | 0.243 s |
| The same with 1,000 tokens, and arguments | **0.096 s** |

The last row covers 281 designed shapes and 1,338 random ones. Large argument values on repeated fields decide the difference, since the comparison budget counts pairs of fields and not the size of their values.

The rule replaces the list of open gaps at `docs/architecture/backend.md:457-463`. A test sends each shape at the limits over the app itself and checks the time.

Not checked: the limits over real HTTP, and the speed of the production server.

## Related

- [The requirement](requirement.md)
- [The plan](plan.md)
