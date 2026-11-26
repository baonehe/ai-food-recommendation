# Plan for 2026-11-26-server-quarter

> [!SUCCESS] Approved
> Created `2026-11-26` · Updated `2026-11-26` · Kind `feature` · Risk `low` · Requirement `268388191 1260`

## Agreed scope

The resolver in `apps/backend/app/graphql/schema.py` and a new test file `apps/backend/tests/test_server_quarter.py`. The frontend stays as it is.

## Options considered

### Option A: `resolver beside serverYear`

A `server_quarter` resolver on `Query` that computes the quarter from `datetime.now(UTC).month`. Costs four lines and one test file.

### Option B: `a service function`

A function in `app/services/` that the resolver calls. Costs a new module for one line of arithmetic.

### Recommendation

Option A, because every other server date field is computed in its resolver.

## Breakdown

1. Add `apps/backend/tests/test_server_quarter.py` with the four acceptance criteria, mirroring `test_server_weekday.py`, and see it fail.
2. Add the `server_quarter` resolver returning `(datetime.now(UTC).month - 1) // 3 + 1`, and see the tests pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_server_quarter.py
- `.github/workflows/ci.yml`
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:95-101`: the `server_year` and `server_month` resolvers.
- `apps/backend/tests/test_server_weekday.py:1-70`: the client fixture, the unreachable database fixture, and the sub-selection error test.

## Blast radius

None: the new field is additive, and nothing outside the file list reads `Query`'s fields by position.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest`
- Unused code: delete
- Base: `ce68056`
- Questions the build may raise: None: the requirement fixes the time zone and the return type.

## Test seams

- The GraphQL endpoint through `TestClient`: catches the field's name, type, and error shape; misses the deployed server's clock.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

- A test run across a quarter boundary could read two quarters; the test accepts the value before or after the request.

## Rollback

A revert of the commit removes the field. Two-way.

## Related

None
