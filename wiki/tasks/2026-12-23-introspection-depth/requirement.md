# introspection-depth

> [!SUCCESS] Agreed
> Created `2026-12-23` · Updated `2026-12-23` · Kind `hotfix`

## What the client asked for

"hotfix: one unauthenticated GraphQL introspection request of about 1.2 KB with nested fragments blocks the whole backend, health included, through graphql-core's default MaxIntrospectionDepthRule. The code on main has it, so production is exposed. The base branch is dev. Never send such a request to production."

## What this actually means

Anyone on the internet can stop the backend for minutes with one small request and no account. While it is stopped, every user waits and the host's health check gets no answer. After this change, a request that explores the API's schema can no longer hold up other requests in production, and the app's own requests work as before.

```mermaid
flowchart LR
  A[Anonymous request that explores the schema] --> B{Exploring allowed here?}
  B -->|no, production| C[Refused at once with BAD_REQUEST]
  B -->|yes, local and CI| D[Schema returned to the developer tools]
  C --> E[Health and other users keep getting answers]
```

## Affected users and systems

- Every user of the web app: the backend stays up
- Backend API in production: refuses schema exploration
- Developers and CI: type generation reads the schema from the local backend
- Render health check: keeps getting its answer

## Constraints

- C1: No request that reproduces the defect is ever sent to production
- C2: The work starts from `dev` and goes back to `dev`
- C3: Type generation keeps working locally and in the "Codegen drift" step of CI
- C4: The safe behavior is the default, so production is protected with no new setting on Render
- C5: No new dependency

## Acceptance criteria

- [ ] AC1: With production settings, the reported request at 22 levels (842 bytes) and at 30 levels (1138 bytes) is refused with code `BAD_REQUEST` and no data within 1 second, and a `health` request sent while it runs returns `ok` within 1 second
- [ ] AC2: A test sends the reported request over POST, GET, and WebSocket, fails before the fix, and passes after it
- [ ] AC3: With production settings, a schema request of 514 bytes that repeats aliases over 7 levels is refused the same way, within the same limits
- [ ] AC4: With production settings, `health`, `appInfo`, and `__typename` return the same answers as before
- [ ] AC5: With the local and CI settings, the standard schema query still returns the schema, and type generation leaves no change in the generated files

## Out of scope

- A limit on request size, aliases, tokens, or request rate for ordinary queries
- Upgrading graphql-core or Strawberry
- Removing the GraphiQL page, which stays at `/graphql` in production without its schema docs
- Protecting a local or CI backend, where schema exploration stays on
- Releasing `dev` to `main`, which is what protects production

## Areas of concern

None: no recorded rule conflicts with the request. The two recorded rules that apply to it are in the root cause report.

## Open questions

## Questions asked

- Symptom? One small anonymous request blocks the whole backend, health included. The library version dates from `f0b37e7` of 2026-11-03 (source: the request, confirmed locally)
- Reproduction? Nested fragments on `__Type`, each spread twice (source: the request, measured locally at 10 to 22 levels)
- Rollback? Revert the hotfix commit through a pull request into `dev`, then `dev` into `main`, so Render deploys again. No database step. The user accepted this on 2026-12-23
- Is a fixed graphql-core available? Not known. The user said to go on without it if PyPI could not be checked, and access to PyPI was not granted

## Recorded rules checked

None: the project has no `wiki/domain/` page. `wiki/SCOPE.md`, `wiki/ARCHITECTURE.md`, and `wiki/CONVENTIONS.md` were read, and nothing in them conflicts.

## Root cause

graphql-core's default introspection depth rule walks a fragment again each time it is spread, so nested fragments cost 2^n steps on the event loop, see [the report](root-cause.md).

## Test fixture

- Accounts: none, the requests are anonymous
- Seed state: none, no data is read
- Files: none
- Commit: `67416b6`, on the local Compose stack of this worktree
- Address: a temporary backend on `127.0.0.1:8099` inside the backend container, started without `GRAPHQL_INTROSPECTION` as in production

Steps:

1. Run `live/probe.py nested` in the backend container. It sends the reported request at 22 levels and `health` 0.2 seconds later, and sends 30 levels only when 22 passed
2. Run `live/probe.py aliased` the same way for the request with aliases

Both runs before the change are in `live-before.tsv`: 4.151 s with `health` at 3.952 s, and 1.188 s with `health` at 0.988 s.

## Related

- [Root cause report](root-cause.md)
- [Plan](plan.md)
