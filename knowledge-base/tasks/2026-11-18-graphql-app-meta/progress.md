# Progress on graphql-app-meta

> [!NOTE] In progress
> Created `2026-11-18` · Updated `2026-11-18` · Started at `f6249a71bebe0c795d24e076d3d2d6d5ac012d2d`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Create `apps/backend/tests/test_app_meta.py` with the seven tests the plan names
- [x] 2. Run `docker compose exec backend uv run pytest tests/test_app_meta.py` and see every test fail (12 failed, 7 passed; see Decisions made without asking)
- [x] 3. Add `APP_META_KEY_PATTERN` and the `app_meta` resolver to `apps/backend/app/graphql/schema.py`
- [x] 4. Run `tests/test_app_meta.py` again and see every test pass
- [x] 5. Run the full backend `pytest`, `ruff check`, `ruff format --check`, and `mypy app`, each exiting 0
- [x] 6. Run `git diff --name-only 843fde4` and check it lists only the planned paths

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

- The seven `test_app_meta_rejects_an_invalid_key_before_reading_the_database` cases passed before `appMeta` existed, because an unknown field also answers `BAD_REQUEST`. Plan item 2 said every test fails. Kept the test. After item 3 the key check moved below the database read for one run, all seven cases failed with `DATABASE_UNAVAILABLE`, and the check went back above the read. Undo: delete the test.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /baozi-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify changed nothing in `schema.py` or `test_app_meta.py`. It was scoped to those two files, because `origin/HEAD..HEAD` holds 14 commits of earlier tasks and this change is not committed.
- Skipped by simplify: the `client` and `unreachable_database` fixtures are copied in 8 test files, and a shared `tests/conftest.py` would remove the copies. It edits 7 files outside this plan's scope, so it is a separate task.
- Skipped by simplify: `post_key` could replace the `{ appMeta(key: "schema_version") }` literal in 3 tests. Two of them assert on `response.status_code` or `response.text`, which `post_key` does not return.

## Blocked on
<!-- Questions waiting on the user or the client. -->
