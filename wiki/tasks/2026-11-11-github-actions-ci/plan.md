# Plan for github-actions-ci

> [!SUCCESS] Approved
> Created `2026-11-11` · Updated `2026-11-11` · Kind `feature` · Requirement `1671633833 9329`

<!-- Status: Draft until the user approves it · Approved once they do ·
     Superseded when /b-plan renames this file to plan.vN.md and writes a new one.
     Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity.
     Requirement: what `plan-gate.sh --requirement-sum` printed for the
     requirement this plan answers. Once requirement.md changes, plan-gate.sh
     refuses the plan until /b-plan plans it again.
     Approved by: absent unless /b-task or /b-plan approved the plan without
     asking. It is `trusted` for a trivial or small plan at the trusted level,
     and `continuous` for a plan of a task a map approved for a continuous
     run links. plan-gate.sh refuses `trusted` unless autonomy-level.sh and
     task-size.sh agree, and `continuous` unless autonomy-level.sh and
     continuous-approval.sh agree. -->

## Options considered

The command text lives in `knowledge-base/operations/commands.md` on the check line, the full suite line, and the production command line with its output path. The workflow file contains those same strings. The contract test fails when the workflow text does not contain them.

### Option A: `one job, one Compose boot`

One job copies the example env file, starts Compose with the wait flag, then runs the check line, the suite line, the build line, and codegen plus a git diff that must be empty.

Backend and frontend gain healthchecks so the wait blocks until ports 8000 and 3000 accept a connection. The cost is a long job, and a lint failure still pays for the boot.

### Option B: `one job per command`

Check, suite, build, and codegen are four jobs. Each copies `.env.example` and boots Compose. The cost is four image pulls and four runs of `uv sync` and `npm ci`.

### Recommendation

Option A, because the four commands share one stack and the boot is the slow part.

## Breakdown

1. Add `tests/test_ci_workflow.py`. It asserts the frontend package has a build script that runs next build, the check and full suite lines contain docker compose exec -T, and the production command and output path are the build line and .next/. Run it and keep the failure.
2. Add the build script and rewrite those `commands.md` lines. Run the test from item 1 and keep the pass.
3. Extend the test so `docker-compose.yml` has a healthcheck on `backend` and on `frontend`. Run it and keep the failure, then add the healthchecks and keep the pass.
4. Extend the test so the workflow contains the three recorded lines, a pull request trigger, a push to main, the Compose wait command, the example env copy, and the codegen diff. Run it and keep the failure, then add the workflow and keep the pass.
5. Extend the test so `CONVENTIONS.md` and `TESTING.md` name `.github/workflows/ci.yml` and the matching command line. Run it and keep the failure, then update both pages and keep the pass.

## Files to touch

<!-- scope:begin -->
- tests/test_ci_workflow.py
- apps/frontend/package.json
- knowledge-base/operations/commands.md
- docker-compose.yml
- .github/workflows/ci.yml
- knowledge-base/CONVENTIONS.md
- knowledge-base/TESTING.md
- apps/frontend/src/gql/graphql.ts
<!-- scope:end -->

## Patterns to mirror

- `docker-compose.yml:12-16`: the db healthcheck keys for the test command, the interval, the timeout, and the retries. Copy that shape onto backend and frontend.
- `knowledge-base/operations/commands.md:16`: an indented `key: command` line. The new check, suite, and build lines keep that shape.
- `apps/frontend/package.json:6-11`: the `scripts` object. Add `build` beside `dev`.

## Blast radius

- `.claude/scripts/final-check.sh` reads the check line and runs it, with a 100 second timeout. The line gains -T before each service name. That flag turns off the terminal allocation and runs the same tools. Checked by reading the script.
- No script reads the `full suite:` line. `/b-test` and `/b-ship` read it from this plan and from `commands.md`.

## Answered up front

- Unused code: delete
- Tests: docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test
- Base: origin/main at c03b428
- Questions the build may raise: exec gains -T because Actions has no terminal, the wait flag needs the new healthchecks, and codegen targets the backend on port 8000.

A dirty generated file stops item 4 for a replan. This machine has no Docker, so Compose is proved on the Actions run, and the local check script still needs a daemon.

## Test seams

- `tests/test_ci_workflow.py` reads the command file, the workflow, Compose, `package.json`, and the two knowledge pages. It catches drift between the recorded lines and the workflow. It misses a stack that fails to boot.
- The `full suite:` line runs Pytest and Vitest inside Compose. It catches the existing app tests. It misses the workflow file, because the backend mount is `apps/backend` only.
- A green Actions run on the pull request catches the runner, `-T`, the wait, the build, and the codegen diff. It misses a later edit that the contract test would catch on the next push.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

- `uv sync` or `npm ci` can outlast the healthcheck retries on a cold runner, so `--wait` fails before the servers listen.
- `next build` can fail for a reason `tsc --noEmit` does not catch.
- Codegen can rewrite `apps/frontend/src/gql/graphql.ts`. That file is outside this scope.
- `final-check.sh` runs the `check:` line. With no local Docker it fails even when the line is right.
- Pull request 16 edits the same paragraphs in `CONVENTIONS.md` and `TESTING.md`.

## Rollback

Revert the merge commit. No migration, no production database, and no deploy. The workflow file is the whole behavior.
