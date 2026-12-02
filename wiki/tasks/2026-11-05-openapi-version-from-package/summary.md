# Summary of 2026-11-05-openapi-version-from-package

> [!NOTE] Draft
> Created `2026-11-05` · Updated `2026-11-05`

## What changed

`GET /openapi.json` now reports the backend's `[project].version` from `apps/backend/pyproject.toml` in `info.version`, where it reported FastAPI's default `0.1.0` before. A new function, `read_project_version(pyproject: Path) -> str`, parses the file with the standard library `tomllib`, and `FastAPI()` receives its result at import time. The installed package metadata is not an option, because `pyproject.toml` has no `[build-system]` and `uv sync` does not install `backend`. A test also patches `app.version.PYPROJECT_PATH` to a temporary file holding `9.9.9` and reloads `app.main`, so it fails when `version=` is lost from `FastAPI()`.

```text
app/main.py
  FastAPI(title=..., version=read_project_version(PYPROJECT_PATH))
    app/version.py
      PYPROJECT_PATH = <app package>/../pyproject.toml
      read_project_version(path)
        missing file         -> FileNotFoundError
        no [project].version -> LookupError("project.version")
        otherwise            -> the version string

tests/test_app_version.py
  client_for_version_9_9_9: patch PYPROJECT_PATH, reload app.main, undo, reload again
```

Read closely: `apps/backend/app/version.py`, and the `client_for_version_9_9_9` fixture in `apps/backend/tests/test_app_version.py`, which reloads `app.main` and must reload it again after the test so later imports read the real file.

## Why

The OpenAPI document did not follow the package version, so a bump of `[project].version` left `info.version` at FastAPI's default. The project owner asked for the two to stay in step, with tests.

## Acceptance criteria

- [x] `GET /openapi.json` returns `info.version` equal to `[project].version` that a test reads from `apps/backend/pyproject.toml` with `tomllib`. The test holds no version literal, so it still passes after a bump. · Evidence: `tests/test_app_version.py::test_openapi_document_carries_the_project_version` passed in the 18-test run on 2026-11-05
- [x] The function that reads the version, given a temporary `pyproject.toml` whose `[project].version` is `9.9.9`, returns `9.9.9`. · Evidence: `tests/test_app_version.py::test_read_project_version_returns_the_version_in_the_file` passed in the same run
- [x] The same function, given a `pyproject.toml` with no `[project].version`, raises an error and returns no version. Given a path where no file exists, it raises an error too. · Evidence: `test_read_project_version_raises_lookup_error_without_a_project_version` and `test_read_project_version_raises_file_not_found_for_a_missing_file` passed in the same run
- [x] With the app's `pyproject.toml` path pointed at a temporary file whose `[project].version` is `9.9.9`, `GET /openapi.json` returns `info.version` `9.9.9`. Removing `version=` from `FastAPI()` in `apps/backend/app/main.py` makes this test fail. The real file's `0.1.0` equals FastAPI's default, so a test against it cannot tell the two apart. · Evidence: `tests/test_app_version.py::test_app_built_from_a_pyproject_with_version_9_9_9_reports_it_in_openapi` passed in the same run. The failing run with `version=` removed is the red step ticked as item 3 in `progress.md`. This ship run did not repeat it, and `git diff apps/backend/app/main.py` shows `version=read_project_version(PYPROJECT_PATH)` in place
- [x] `info.title` stays `AI Food Recommendation API`, and the tests in `apps/backend/tests/` pass with `docker compose exec backend uv run pytest`. · Evidence: `tests/test_app_title.py` passed and the whole suite reported `18 passed in 2.84s`, run with the plan's one-off container command (see Tests), which mounts this worktree instead of the main checkout

## Tests

Command, from **Answered up front** in `plan.md` version 2:

```text
docker compose --project-directory /home/baotdg/source/workspace/ai-food-recommendation run --rm --no-deps -v /home/baotdg/orca/workspaces/ai-food-recommendation/feat-openapi-version-from-package/apps/backend:/app backend uv run pytest
```

Result: `18 passed in 2.84s`, made of `test_app_info.py` (9), `test_app_title.py` (1), `test_app_version.py` (5), and `test_health.py` (3). `operations/commands.md` lists `docker compose exec backend uv run pytest`, but the running backend container mounts the main checkout, so it would test another task's code. The one-off container mounts this worktree.

Not tested:

- A deploy where `pyproject.toml` is not beside `app/`. No deploy exists yet.
- How uvicorn reports a startup failure when the file or the field is missing.
- The failure of the `9.9.9` OpenAPI test when `version=` is removed, in this ship run. `progress.md` records it from the build.
- Lint, type check, and build. `operations/commands.md` records none of them.

## Evidence

None recorded.

## Merge danger

None outside the test file: item 3 changes only `apps/backend/tests/test_app_version.py`. The reload replaces `app.main.app` while the test runs. `tests/test_app_info.py:9`, `tests/test_app_title.py:4`, and `tests/test_health.py:7` bind `app` at import, before any test runs, so they keep the original object. The fixture reloads `app.main` after undoing the patch, so a later import of `app.main.app` reads the real file.

The change from `plan.v1.md`, items 1 and 2, is in this diff too and has its own blast radius: `app.main` is imported by `tests/test_app_info.py:9`, `tests/test_app_title.py:4`, `tests/test_health.py:7`, and by uvicorn through `app.main:app` in `docker-compose.yml:24`. Each import now reads `pyproject.toml`. The Compose mount `./apps/backend:/app` puts the file at `/app/pyproject.toml`, beside `/app/app/`, which is where `PYPROJECT_PATH` points, and pytest runs from `/app` with `pythonpath = ["."]`. A search of `apps/backend` for `openapi` finds only `test_app_title.py`, which reads `info.title`, unchanged. No other code reads `info.version`.

## Handover checklist

- [x] Acceptance criteria: all five criteria have a passing test, listed above.
- [ ] Lint, type check, tests, build: tests pass (18 passed). Not verified: lint, type check, and build, because `operations/commands.md` records no command for them and no linter is configured.
- [x] Architecture, design system, API contract: `review.md` is Cleared at round 2 and `review-gate.sh` exited 0, with no open 🔴 finding.
- [x] Tests for new behavior: the reader has three tests and the OpenAPI document has two.
- [x] Secrets: `git status` lists no `.env` file, and the three code files hold no key.
- [x] Documentation: no README, API doc, or ADR mentions OpenAPI or `pyproject.toml`, so none needs an update. A deployment note is deferred below.

## Decisions made without asking

None.

## Knowledge base updates

Deferred to `/b-knowledge`. None applied.

1. `operations/setup.md`, deferred: add that the backend reads `pyproject.toml` from the directory above the `app` package at import time and fails to start when the file or `[project].version` is missing, so any deploy of the backend must ship `pyproject.toml` beside `app/`. Run `/b-knowledge operations`.
2. `operations/commands.md`, deferred: the full-suite entry says no test exists and lists the `docker compose exec` command. This diff did not change it. Under a worktree the exec command tests the main checkout's code, and the one-off container in this task's plan tests the worktree. The planned task `2026-11-03-operations-commands` may cover it.

`sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer.

## Rollback

Two-way. Revert the commit. The OpenAPI document goes back to FastAPI's default `0.1.0`.

## Deployment

None.

## Open items

- Danger: a deploy that copies only `app/` without `pyproject.toml` fails at startup. No deploy exists yet, and the requirement chose failure over a default.
- Danger: the `client_for_version_9_9_9` fixture leaves `app.main.app` on `9.9.9` for any module imported later in the run if it fails to reload `app.main` after the patch.
- Test Result: lint, type check, and build are Not verified, because no command for them is recorded.
- Test Result: this ship run did not repeat the red step that removes `version=` from `main.py`, so criterion 4's failing run rests on the record in `progress.md`.
