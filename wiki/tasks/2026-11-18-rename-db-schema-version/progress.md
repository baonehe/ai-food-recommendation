# Progress on rename-db-schema-version

> [!NOTE] In progress
> Created `2026-11-18` · Updated `2026-11-18` · Started at `7d5ce7f62187677127d7f4deadc40ffe35f8e261`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Change `APP_INFO_QUERY` in `apps/backend/tests/test_app_info.py` to `{ appInfo { dbSchemaVersion } }` and the expected key to `dbSchemaVersion`. Add a test that `{ appInfo { schemaVersion } }` reports `BAD_REQUEST`. Run the file on the base and record the failures.
- [x] 2. Rename `schema_version` to `db_schema_version` in `AppInfo` and in `Query.app_info` in `apps/backend/app/graphql/schema.py`. Watch the file pass.
- [x] 3. Run the full backend suite, then `ruff check`, `ruff format --check`, and `mypy app`.

Full backend suite on 2026-11-18: `31 passed`.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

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

## Blocked on
<!-- Questions waiting on the user or the client. -->
