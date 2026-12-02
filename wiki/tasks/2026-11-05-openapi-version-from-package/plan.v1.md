# Plan for openapi-version-from-package

> [!SUCCESS] Approved
> Created `2026-11-05` · Updated `2026-11-05` · Kind `feature` · Requirement `38343687 4525`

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

### Option A: a reader function in `app/version.py`, called from `FastAPI()`

The data shape is one `str`. `read_project_version(pyproject: Path) -> str` opens the file, parses it with `tomllib`, and returns `[project].version`. It raises `LookupError` when the table or the field is missing or the value is not a string, and lets `FileNotFoundError` from opening a missing file propagate. `app/version.py` also holds `PYPROJECT_PATH`, the `pyproject.toml` one directory above the `app` package. `apps/backend/app/main.py` passes `version=read_project_version(PYPROJECT_PATH)` to `FastAPI()`. The test can call the function on a temporary file, and the app fails at import when the read fails.

### Option B: read the file inline in `main.py`

Parse `pyproject.toml` at the top of `main.py` and pass the value to `FastAPI()`. One file changes, but the reader can only be tested by importing the app, so the `9.9.9` test and the missing-field test would need to reload `app.main` against a patched path.

### Recommendation

Option A, because the requirement asks for a test of the reader on a temporary file, and a function that takes the path is the only shape that test can call directly.

## Breakdown

1. Add `apps/backend/tests/test_app_version.py` with four tests: `GET /openapi.json` returns `info.version` equal to `[project].version` read from `apps/backend/pyproject.toml` with `tomllib`; the reader returns `9.9.9` from a temporary file holding it; the reader raises `LookupError` on a file with no `[project].version`; the reader raises `FileNotFoundError` on a path with no file. Watch them fail.
2. Add `apps/backend/app/version.py` with `PYPROJECT_PATH` and `read_project_version`, and pass `version=read_project_version(PYPROJECT_PATH)` to `FastAPI()` in `apps/backend/app/main.py`. Watch the new tests and the whole suite pass, with `test_app_title.py` still green.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/version.py
- apps/backend/app/main.py
- apps/backend/tests/test_app_version.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/services/app_info.py:6-10`: a function with full type hints that raises `LookupError` naming the missing key.
- `apps/backend/tests/test_app_title.py:1-17`: the `client` fixture around `app` and an assertion on one `info` field of `GET /openapi.json`.
- `apps/backend/tests/test_health.py:24-29`: test naming as a sentence and one blank line between act and assert.

## Blast radius

`app.main` is imported by `tests/test_app_info.py:9`, `tests/test_app_title.py:4`, `tests/test_health.py:7`, and by uvicorn through `app.main:app` in `docker-compose.yml:24`. Each import now reads `pyproject.toml`. The Compose mount `./apps/backend:/app` puts the file at `/app/pyproject.toml`, beside `/app/app/`, which is where `PYPROJECT_PATH` points, and pytest runs from `/app` with `pythonpath = ["."]`. A search of `apps/backend` for `openapi` finds only `test_app_title.py`, which reads `info.title`, unchanged. No other code reads `info.version`.

## Answered up front

- Unused code: keep
- Tests: `docker compose --project-directory /home/baotdg/source/workspace/ai-food-recommendation run --rm --no-deps -v /home/baotdg/orca/workspaces/ai-food-recommendation/feat-openapi-version-from-package/apps/backend:/app backend uv run pytest`
- Base: `bc13c83`, the head of `main`, which `base-ref.sh` names as `origin/HEAD` in the worktree. The work stays on `feat/openapi-version-from-package` in `/home/baotdg/orca/workspaces/ai-food-recommendation/feat-openapi-version-from-package`.
- Questions the build may raise: Why not `docker compose exec backend uv run pytest`? Answer: the running backend container mounts the main checkout's `apps/backend`, so it would test the other task's code. The one-off container above mounts the worktree's `apps/backend` on `/app`, uses the running `db`, and collected the 13 existing tests on 2026-11-05.

## Test seams

- `GET /openapi.json` through `TestClient`. It catches a missing or wrong `version` argument and a version that differs from the file. It misses a deploy where `pyproject.toml` is not beside `app/`.
- `read_project_version` on a file in `tmp_path`. It catches a hardcoded version and a missing-field read that returns a default. It misses how uvicorn reports the failure at startup.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

A deploy that copies only `app/` without `pyproject.toml` fails at startup. No deploy exists yet, and the requirement chose failure over a default.

## Rollback

Revert the commit. The OpenAPI document goes back to FastAPI's default `0.1.0`.
