# Review brief of introspection-depth

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Round `2`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

The backend now refuses any request that explores the API's schema (introspection) with `BAD_REQUEST`, before the slow checks run, unless `GRAPHQL_INTROSPECTION` is exactly `on`.

```mermaid
flowchart TD
  A["Request over POST, GET, or WebSocket"] --> B["Query is parsed"]
  B --> C{"GRAPHQL_INTROSPECTION is on?"}
  C -->|"yes, local and CI"| D["All default validation rules"]
  C -->|"no, production"| E["Drop MaxIntrospectionDepthRule"]
  E --> F{"NoSchemaIntrospectionCustomRule alone: schema field found?"}
  F -->|"yes"| G["BAD_REQUEST, other rules skipped"]
  F -->|"no"| H["Remaining validation rules"]
  D --> I["Execute if valid"]
  H --> I
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- Does the reported request still block the backend? → No · with the variable unset, the 30-level request was refused in 0.001 s in process, but the concurrent `health` check of AC1 has not run on a live server since the fix.
- (!) Can another small request still block it? → Yes · an 825-byte query without introspection held the event loop for 0.45 s in round 1, and `requirement.md` puts limits on ordinary queries out of scope.
- (!) Is production safe once this merges into `dev`? → Not yet · production deploys from `main`, so it stays exposed until `dev` is released, and that release also carries `databaseReachable`.
- Does Render need a new setting? → No · neither `render.yaml` nor the backend `Dockerfile` sets the variable, and a missing value refuses; the Render dashboard itself was not checked.
- Do the app's own queries still work? → Yes · `test_ordinary_queries_still_answer` gets the expected `__typename`, `health`, and `appInfo` with the variable unset.
- Does type generation still work? → Yes, locally · `docker-compose.yml` sets the variable to `on`, and a local codegen run changed no generated file; the CI step runs only after a push.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Schema extension

A Strawberry schema extension is a class whose hooks run around each stage of a GraphQL operation, such as parsing, validation, and execution. It belongs to the schema, not to a route, so every way into the schema passes through it.

`IntrospectionOffByDefault` in `apps/backend/app/graphql/schema.py` uses the `on_validate` hook. The code before its `yield` runs before Strawberry validates, and the tests send the nested, conflicting-alias, and repeated-alias requests over POST, GET, and WebSocket.

### Cheap check first

When a request can be refused for a simple reason, the check for that reason runs alone, before any check whose cost the sender controls.

The hook calls `validate` with `NoSchemaIntrospectionCustomRule` alone and `max_errors=1`, then puts any refusal in `pre_execution_errors`. Strawberry skips its own validation when that field is set. The conflicting-alias request that took 1.3 s in round 1 is now refused in 0.006 s, with 317 bytes of errors instead of 2.6 MB.

### Safe default

A safe default means that a missing or mistyped setting gives the protected behavior, so nobody has to remember to turn protection on.

Only the exact value `on` allows introspection. `test_only_the_value_on_turns_introspection_on` checks that an empty value, `off`, `ON`, `1`, `true`, and ` on` all refuse it.

### A test that fails when the slow code runs

Timing tests are often unreliable, so a test can replace the slow code with one that raises, and fail whenever it is called.

The `slow_rule_raises` fixture does this to `MaxIntrospectionDepthRule`. The nested request is sent at 16 levels, which took about 0.06 s before the fix, so a regression fails the test without hanging the suite.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

Once released, a stranger can no longer stop the app for everyone with a schema request, while developers keep reading the schema from the local backend.

```mermaid
flowchart LR
  subgraph Before
    A1["Anonymous schema request of about 1 KB"] --> A2["Slow checks hold the only event loop"]
    A2 --> A3["Users and the health check wait"]
  end
  subgraph After
    B1["Anonymous schema request of about 1 KB"] --> B2["Refused with BAD_REQUEST"]
    B2 --> B3["Users and the health check keep getting answers"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- Production no longer shows its schema: the GraphiQL page at `/graphql` still opens there, but without schema docs.
- The protection depends on one variable: setting `GRAPHQL_INTROSPECTION` to `on` on Render reopens the defect, and only `docs/deploy.md` warns against it.
- Ordinary queries stay unbounded: many conflicting aliases on `appInfo` still hold the event loop, as `docs/architecture/backend.md` now says.
- A misplaced `__schema`, such as one under `health`, passes the early refusal and is refused by the remaining rules, so with conflicting aliases it costs as much as an ordinary query. This is the open suggestion in `review.md`.
- A refusal is less detailed: it names one refused field, and a query with more also gets "Too many validation errors".
- The hook reads `context.schema._schema`, a private Strawberry attribute, so a Strawberry upgrade can break it.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-23: Turn introspection off by default instead of rewriting the slow rule, because a rewritten rule would leave the repeated-alias request open.
- 2026-12-23: Read the variable on each operation, so a test can change it without reloading the app.
- 2026-12-23: Accept only the exact value `on`, so a typo leaves introspection off.
- 2026-12-23: Roll back by reverting the commit through `dev` and then `main`, with no database step. A rollback reopens the defect.
- Round 1: Run the refusal rule alone and stop at its first error, after the review showed that the rules beside it could still block the event loop for 1.3 s.
- Round 1: Keep `MaxIntrospectionDepthRule` removed, because a `__schema` under an ordinary field passes the early refusal and would still reach it.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** Refuse early when a public endpoint has a feature that only developers need and whose cost the sender controls.
- **Where it stops.** It bounds only the requests it refuses. Ordinary queries need their own limit, and `MaxAliasesLimiter` and `QueryDepthLimiter` of strawberry-graphql 0.339.1 are unsafe for that, because both walk a fragment again at each spread.
- **To practise.** On the local backend only, move `NoSchemaIntrospectionCustomRule` back into `validation_rules`, run `apps/backend/tests/test_introspection.py`, and explain why `test_conflicting_aliases_are_refused_before_they_are_compared` fails.

Keywords: `GraphQL introspection` · `event loop blocking` · `query complexity`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Review](review.md)
- [Requirement](requirement.md)
- [Plan](plan.md)
- [Root cause report](root-cause.md)
