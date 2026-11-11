# Progress on github-actions-ci

> [!NOTE] In progress
> Created `2026-11-11` · Updated `2026-11-11` · Started at `5298f9c50cd53265a0b2455d63452285ad527617`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown

- [x] 1. Add `tests/test_ci_workflow.py`. It asserts the frontend package has a build script that runs next build, the check and full suite lines contain docker compose exec -T, and the production command and output path are the build line and .next/. Run it and keep the failure.
- [x] 2. Add the build script and rewrite those `commands.md` lines. Run the test from item 1 and keep the pass.
- [x] 3. Extend the test so `docker-compose.yml` has a healthcheck on `backend` and on `frontend`. Run it and keep the failure, then add the healthchecks and keep the pass.
- [x] 4. Extend the test so the workflow contains the three recorded lines, a pull request trigger, a push to main, the Compose wait command, the example env copy, and the codegen diff. Run it and keep the failure, then add the workflow and keep the pass.
- [x] 5. Extend the test so `CONVENTIONS.md` and `TESTING.md` name `.github/workflows/ci.yml` and the matching command line. Run it and keep the failure, then update both pages and keep the pass.

## Scope changes

- `apps/frontend/src/gql/graphql.ts`: the first Actions run showed codegen adds `health` to `Query`. The committed file was generated before that field. `plan.v1.md` is the plan from before this path.

## Decisions made without asking

- The run instruction was to continue through plan, implement, test, and ship after Ella agreed the requirement. The plan was approved on that instruction. Setting the plan back to Draft and running `/b-plan` undoes it.
- The workflow checks out with `actions/checkout@v7`, the current major release. Undo by pinning an older major.
- Item 1 failed with `KeyError: 'build'` from `python3 tests/test_ci_workflow.py`. Item 2 then printed `OK` for that test.
- Item 3 failed because the backend service block had no healthcheck, then passed after the healthchecks. Item 4 failed because the workflow file was missing, then passed. Item 5 failed because the conventions page did not name the workflow, then the contract test printed OK for 4 tests.
- The backend healthcheck calls `python3` because the image is the Python 3.12 bookworm image with uv installed. The frontend healthcheck calls `node` because the image is `node:22`. A cold `npm ci` outlasted a 30 second start period, so both healthchecks use a 300 second start period, a 15 second interval, and 40 retries. Undo by deleting the two healthcheck blocks.
- `TESTING.md` said no test exists. The suites do exist, so the intro now names them. Undo by restoring that sentence.

## Tried and failed

## Discoveries

- `knowledge-base/CONVENTIONS.md` still says migrations are planned and not created yet. `apps/backend/alembic/versions/` exists. Pull request 16 rewrites that sentence. `/b-knowledge conventions`

## Noticed

## Blocked on
