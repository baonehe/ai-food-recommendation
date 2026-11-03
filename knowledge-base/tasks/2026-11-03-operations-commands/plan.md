# Plan for operations-commands

> [!SUCCESS] Approved
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature` · Requirement `2791614430 2370`

## Options considered

The data shape is the two operations pages. `stop-gate-hook.sh` reads the `check:` line under the lint heading, and `batch-preflight.sh` reads the `full suite:` line. Both treat only an empty value, `none`, `None`, or `____` as missing.

### Option A: `one check command for both apps`

The `check:` line runs the frontend and backend checks in one command through Compose. The cost is that the check needs the containers running.

### Option B: `host commands`

The `check:` line runs `npm` and `uv` on the host. The cost is that every developer needs Node 22 and uv installed on the host as well as Docker, which `setup.md` would then have to require.

### Recommendation

Option A, because Docker is the only host requirement the earlier slices set.

## Breakdown

1. Add `apps/backend/alembic/script.py.mako`, the template `alembic revision` needs, and run the revision command once to check it, then delete the test migration.
2. Rewrite `knowledge-base/operations/commands.md` with the real commands, and time the `check:` command from the project root.
3. Rewrite `knowledge-base/operations/setup.md` with the version files, the steps from a clean clone, and the proving command with its output.

## Files to touch

<!-- scope:begin -->
- apps/backend/alembic/script.py.mako
- knowledge-base/operations/commands.md
- knowledge-base/operations/setup.md
<!-- scope:end -->

## Patterns to mirror

- `knowledge-base/operations/commands.md` today: keep each heading and the `key: value` lines that the scripts parse.

## Blast radius

- `.claude/scripts/stop-gate-hook.sh` runs the new `check:` line after every turn that changed code, with a 100-second timeout. Checked by reading the script.
- `.claude/scripts/batch-preflight.sh` runs the new `full suite:` line before a batch. Today it would run `none yet` as a command. Checked by reading the script.

## Answered up front

- Unused code: delete
- Tests: `docker compose exec backend uv run pytest` and `docker compose exec frontend npm test`
- Base: `origin/main` after `2026-11-03-frontend-typed-query` merges
- Questions the build may raise: If the check needs over a minute, `commands.md` names the faster subset and says so.

## Test seams

- Running the `check:` and `full suite:` lines from the project root catches a wrong command. It misses nothing else in this slice.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Agents

## Why one task

Within limit: 3 files, limit 15.

## Risks

- A `check:` command that needs running containers fails the stop gate when Compose is down.

## Rollback

Revert the merge commit. The operations pages fall back to `none yet`.
