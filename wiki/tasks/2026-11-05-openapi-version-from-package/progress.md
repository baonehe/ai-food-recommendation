# Progress on 2026-11-05-openapi-version-from-package

> [!SUCCESS] Complete
> Created `2026-11-05` · Updated `2026-11-05` · Started at `bc13c83c804d0bdc6813d294a7a04be8f767f166`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Add `apps/backend/tests/test_app_version.py` with four tests: `GET /openapi.json` returns `info.version` equal to `[project].version` read from `apps/backend/pyproject.toml` with `tomllib`; the reader returns `9.9.9` from a temporary file holding it; the reader raises `LookupError` on a file with no `[project].version`; the reader raises `FileNotFoundError` on a path with no file. Watch them fail.
- [x] 2. Add `apps/backend/app/version.py` with `PYPROJECT_PATH` and `read_project_version`, and pass `version=read_project_version(PYPROJECT_PATH)` to `FastAPI()` in `apps/backend/app/main.py`. Watch the new tests and the whole suite pass, with `test_app_title.py` still green.
- [x] 3. Add a test to `apps/backend/tests/test_app_version.py` that patches `app.version.PYPROJECT_PATH` to a temporary file holding `9.9.9`, reloads `app.main`, and expects `info.version` `9.9.9` from `GET /openapi.json`. Restore and reload `app.main` after the test. Remove `version=` from `main.py` temporarily and watch the test fail, then put it back and watch the whole suite pass.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- The `GET /openapi.json` test passed before the implementation, so it was not in the failing set at item 1 (only the import error failed). `[project].version` is `0.1.0`, which is also FastAPI's default (measured with `FastAPI().version`). That test cannot catch a missing `version=` argument until the version in `pyproject.toml` changes. The `9.9.9` test covers the reader, not the wiring in `main.py`. Plan's Test seams claim for that test holds only after the first version bump.

## Blocked on
<!-- Questions waiting on the user or the client. -->
