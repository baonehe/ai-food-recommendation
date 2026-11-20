# Summary of github-actions-ci

> [!NOTE] Draft
> Created `2026-11-11` · Updated `2026-11-11`

## What changed

`.github/workflows/ci.yml` starts Compose from `.env.example` and runs the check line, the full suite line, and the frontend production build recorded in `knowledge-base/operations/commands.md`. It then runs codegen and fails when `apps/frontend/src/gql/graphql.ts` would change. The check and suite lines use `docker compose exec -T` so they run on a runner with no terminal.

```text
.github/workflows/ci.yml
  pull_request and push to main
  cp .env.example .env
  docker compose up -d --wait
  check line, full suite line, npm run build, codegen diff
```

Read the workflow and the three command lines. Backend and frontend healthchecks are what make `--wait` block until the servers listen.

## Why

A pull request could merge with no lint, type check, test, or build, because the repository had no workflow. Step 1.5 of the engineering playbook asks CI to run those checks.

## Acceptance criteria

- [x] A file under `.github/workflows/` runs on every pull request and on every push to main. · Evidence: `.github/workflows/ci.yml` and run 42985803248, triggered by pull_request, conclusion success
- [x] The workflow starts the db, backend, and frontend services from the variables in `.env.example`. The workflow file holds no production database URL and no API key. · Evidence: the Start step logged all three services Healthy, and the workflow step is `cp .env.example .env`
- [x] The workflow runs the `check:` line from `knowledge-base/operations/commands.md`. When that command exits non-zero, the workflow run fails. · Evidence: the Lint and types step ran that line and printed `All checks passed!`
- [x] The workflow runs the `full suite:` line from the same file. When that command exits non-zero, the workflow run fails. · Evidence: the Tests step printed `18 passed` and `14 passed`
- [x] The workflow runs those two lines as written in `commands.md`. When a line cannot run in GitHub Actions as written, this task updates that line, and the workflow runs the updated line with the stack up. · Evidence: both lines contain `docker compose exec -T`, and the contract test passed on the runner
- [x] A workflow run on the tree this task ships ends in success. · Evidence: https://github.com/baonehe/ai-food-recommendation/actions/runs/42985803248 conclusion success
- [x] The workflow runs the frontend production build inside the frontend service and fails the run when that build exits non-zero. The build script in `apps/frontend/package.json` runs next build. `commands.md` records that command and `.next/` as its output path. · Evidence: the Build step printed `Compiled successfully in 4.3s` and the `/` route
- [x] The workflow fails the run when a fresh codegen against the running backend would change `apps/frontend/src/gql/graphql.ts`. · Evidence: run 42985409077 failed on the missing `health` field, and run 42985803248 passed after that field was committed
- [x] `knowledge-base/CONVENTIONS.md` says the workflow runs the `check:` line. `knowledge-base/TESTING.md` says the workflow runs the `full suite:` line. The same sections do not say that no workflow runs those commands. · Evidence: both pages name `.github/workflows/ci.yml`, and `nothing runs one` is gone from CONVENTIONS.md

## Tests

Command, on the GitHub-hosted runner in run 42985803248:

```text
docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test
```

Result: 18 passed, 14 passed. The lint step and the build step in the same run passed. `python3 tests/test_ci_workflow.py` printed OK for 4 tests.

This machine could not finish `uv sync` or `npm ci` inside Docker, so the suite was not repeated here.

## Evidence

None recorded.

## Merge danger

- `.claude/scripts/final-check.sh` reads the check line and runs it, with a 100 second timeout. The line gains -T before each service name. That flag turns off the terminal allocation and runs the same tools. Checked by reading the script.
- No script reads the `full suite:` line. `/b-test` and `/b-ship` read it from this plan and from `commands.md`.

## Handover checklist

- [x] Acceptance criteria · Evidence: the nine criteria above, each with the Actions run or the contract test
- [x] Lint, type check, tests, build · Evidence: run 42985803248, lint, 18 pytest, 14 vitest, and `Compiled successfully`
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared in round 1 and holds no open 🔴 finding
- [x] Tests for new behavior · Evidence: `tests/test_ci_workflow.py` passed 4 tests on the runner
- [x] Secrets · Evidence: the workflow copies `.env.example` and commits no `.env`
- [x] Documentation · Evidence: `CONVENTIONS.md`, `TESTING.md`, and `commands.md` name the workflow and the commands it runs

## Decisions made without asking

- The run instruction was to continue through plan, implement, test, and ship after Ella agreed the requirement. The plan was approved on that instruction. Setting the plan back to Draft and running `/b-plan` undoes it.
- The workflow checks out with `actions/checkout@v7`, the current major release. Undo by pinning an older major.
- Item 1 failed with `KeyError: 'build'` from `python3 tests/test_ci_workflow.py`. Item 2 then printed `OK` for that test.
- Item 3 failed because the backend service block had no healthcheck, then passed after the healthchecks. Item 4 failed because the workflow file was missing, then passed. Item 5 failed because the conventions page did not name the workflow, then the contract test printed OK for 4 tests.
- The backend healthcheck calls `python3` because the image is the Python 3.12 bookworm image with uv installed. The frontend healthcheck calls `node` because the image is `node:22`. A cold `npm ci` outlasted a 30 second start period, so both healthchecks use a 300 second start period, a 15 second interval, and 40 retries. Undo by deleting the two healthcheck blocks.
- `TESTING.md` said no test exists. The suites do exist, so the intro now names them. Undo by restoring that sentence.

## Knowledge base updates

Deferred to `/b-knowledge`.

- Deferred. `knowledge-base/CONVENTIONS.md`, section "Where migrations live". It still says the versions directory is planned and not created. `apps/backend/alembic/versions/` exists. Pull request 16 rewrites that sentence.

## Rollback

Two-way. Revert the merge commit. No migration, no production database, and no deploy. The workflow file is the whole behavior.

## Deployment

None. No new environment variable. GitHub has no required check, and this task does not add one.

## Open items

- Danger: a cold install that outlasts the healthcheck window fails the workflow before the servers listen.
- Test Result: package downloads inside Docker timed out on this machine, so the check line was not finished locally. Run 42985803248 is the execution of that line.
