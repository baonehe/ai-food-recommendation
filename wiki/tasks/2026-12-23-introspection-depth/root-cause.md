# Root cause of introspection-depth

> [!QUOTE] Recorded
> Created `2026-12-23` · Updated `2026-12-23`

## 2026-12-23

### Root cause

`MaxIntrospectionDepthRule` of graphql-core 3.3.1 walks a fragment again every time it is spread: `_check_depth` (`graphql/validation/rules/max_introspection_depth_rule.py:39`) removes the fragment from its visited set on the way out (line 64), so the set stops cycles only, and two spreads per fragment double the work at each level. The rule is on by default (`graphql/validation/specified_rules.py:130`), and `apps/backend/app/graphql/schema.py:124` builds the schema without replacing it. Validation runs synchronously on the event loop of the one uvicorn process, so `health`, which Render checks on the same endpoint (`render.yaml:9`), waits too. `main` has the same schema line and the same lock file, both since `f0b37e7` (2026-11-03).

Proof, local only: `docker exec -i ai-food-recommendation-hotfix-backend-1 … python -`, calling graphql-core's `validate()` on the reproduction query.

| Levels | Bytes | Default rules | Without this rule |
| --- | --- | --- | --- |
| 16 | 620 | 0.058 s | 0.003 s |
| 18 | 694 | 0.245 s | 0.004 s |
| 20 | 768 | 0.96 s | 0.006 s |
| 30 | 1138 | not run, about 17 minutes by extrapolation | 0.007 s |

Over HTTP at 22 levels (842 bytes), the request took 4.151 s and a concurrent `{ health }` took 3.952 s, against 0.001 s idle: `live/nested-introspection-failure-1.log`.

### What the fix sets running

Once the slow rule is gone, the query reaches execution, unless introspection is refused.

- The reported query is harmless in execution, because field collection skips a fragment it already visited (`graphql/execution/collect_fields.py:280`): 0.0004 s at 100 levels.
- An introspection query that repeats aliases at each level is not harmless, and it is reachable today. It uses two counted lists, below the rule's limit of 3. With 3 aliases over 7 levels, 514 bytes took 1.188 s and held `health` for 0.988 s: `live/aliased-introspection-failure-1.log`.
- The other validation rules are not exponential. Overlapping fields is quadratic and capped: 0.33 s for 5.6 KB.
- HTTP POST, HTTP GET, and both WebSocket protocols use the one `schema` object, so a guard on the schema covers all of them. A guard on the POST route would not.

Introspection has these consumers: codegen (`apps/frontend/codegen.ts:4`), run locally and by "Codegen drift" (`.github/workflows/ci.yml:38-42`), both against the Compose backend, and the GraphiQL page the router serves at `/graphql`. The web app does not use it at runtime.

| Recorded rule | Held by |
| --- | --- |
| Slow work must not stop other requests: `docs/architecture/backend.md:435`, `docs/architecture/README.md:99` and `:318`, added by `e9105bb` | `apps/backend/tests/test_event_loop.py:15`, for a slow resolver only. Nothing holds it for validation or introspection |
| The API entry point checks the shape and size of input: `docs/architecture/README.md:305`, added by `4d31025` | Nothing holds it for the query document |

### Same cause elsewhere

- apps/backend/app/graphql/schema.py:124: an introspection query with repeated aliases blocks the backend during execution, the same effect by another path · Verified: run

There is one schema and one router, and a search of the app code and docs for introspection, `validation_rules`, `MaxTokens`, `MaxAliases`, and `QueryDepth` returned nothing else. Three Strawberry extensions that look like a fix are not one:

- `DisableIntrospection` adds a rule and keeps the slow one: 0.063 s against 0.058 s at 16 levels.
- `MaxAliasesLimiter` has the same exponential walk: 0.36 s at 18 levels.
- `QueryDepthLimiter` has it too: 0.99 s at 18 levels, even without introspection.

### Fix at the root

One extension on the schema refuses introspection unless an environment variable turns it on. It takes `MaxIntrospectionDepthRule` out of the operation's rules and puts graphql-core's `NoSchemaIntrospectionCustomRule` in. Adding the second without removing the first leaves the defect. Tried in memory: the reported query at 30 levels was refused in 0.008 s, an aliased query in 0.024 s, and `{ health __typename }` still worked. The refusal held over POST, GET, and `graphql-transport-ws`.

The rule goes beside pattern 11 of `docs/architecture/backend.md`: validation and execution of the query document also run on the event loop, so their cost must be bounded. A test on the real app fails when introspection is reachable again without the variable.

Not checked: whether a newer graphql-core fixes the rule, because access to PyPI was not granted, and production itself, whose exposure is read from the code and lock file on `main`.

## Related

- [The requirement](requirement.md)
