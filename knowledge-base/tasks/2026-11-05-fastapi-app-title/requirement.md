# fastapi-app-title

> [!SUCCESS] Agreed
> Created `2026-11-05` · Updated `2026-11-05` · Kind `fix`

## What the client asked for

Quick fix: đặt title cho FastAPI app trong apps/backend/app/main.py là "AI Food Recommendation API".

## What this actually means

The FastAPI app in `apps/backend/app/main.py` is built with `FastAPI()` and has the default title. It gets the title `AI Food Recommendation API`, so the OpenAPI document and the docs pages show that name.

## Acceptance criteria

- [ ] `app.title` in `app.main` equals `AI Food Recommendation API`.
- [ ] `GET /openapi.json` returns a document whose `info.title` is `AI Food Recommendation API`.
- [ ] The `/graphql` route and the CORS settings behave as before, and the tests in `apps/backend/tests/test_app_info.py` still pass.

## Out of scope

- Any other FastAPI setting, such as version, description, or docs URLs.
- The GraphQL schema and the frontend.

## Open questions

None.

## Questions asked

- Q1: Which flow and checkout? Answer: preset `quick-fix` on the main checkout, branch `chore/upgrade-baoos`, with a minimal requirement and plan written by the assistant.

## Recorded rules checked

None: the request changes one constructor argument and touches no page under `knowledge-base/domain/`.
