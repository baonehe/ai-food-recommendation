# Plan for openapi-version-from-package

> [!SUCCESS] Approved
> Created `2026-11-05` · Updated `2026-11-05` · Kind `feature` · Requirement `467743642 5137`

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

Version 2. `plan.v1.md` was built, tested, and reviewed. This version adds breakdown item 3, the test of the `version=` wiring in `main.py` that `review.md` raised as a 🟡. Items 1 and 2 are done and stay ticked in `progress.md`.

## Options considered

### Option A: patch `app.version.PYPROJECT_PATH` and reload `app.main`

A fixture writes a `pyproject.toml` with `version = "9.9.9"` to `tmp_path`, sets `app.version.PYPROJECT_PATH` to it with `monkeypatch.setattr`, and runs `importlib.reload(app.main)`. The reload re-runs `from app.version import PYPROJECT_PATH, read_project_version` at `apps/backend/app/main.py:8`, so the new `app` reads `9.9.9`. The test reads `info.version` from that `app` through `TestClient`. After the test, the fixture undoes the patch and reloads `app.main` again, so `app.main.app` reads the real file. The other test modules imported `app` before this one ran and keep their own object, so they are not affected. The whole change is in the test file.

### Option B: build the app in a factory that takes the path

Move the `FastAPI()` call into `create_app(pyproject: Path) -> FastAPI` and keep `app = create_app(PYPROJECT_PATH)` in `main.py`. The test calls the factory with the temporary file and needs no reload. It changes `main.py` a second time and adds a function only the test calls, for a change the reload already covers.

### Recommendation

Option A, because it tests the module-level `app` uvicorn serves and changes no production code.

## Breakdown

1. Done in version 1: `apps/backend/tests/test_app_version.py` with the four tests of the OpenAPI version and of `read_project_version`.
2. Done in version 1: `apps/backend/app/version.py`, and `version=read_project_version(PYPROJECT_PATH)` in `FastAPI()` at `apps/backend/app/main.py:12`.
3. Add a test to `apps/backend/tests/test_app_version.py` that patches `app.version.PYPROJECT_PATH` to a temporary file holding `9.9.9`, reloads `app.main`, and expects `info.version` `9.9.9` from `GET /openapi.json`. Restore and reload `app.main` after the test. Remove `version=` from `main.py` temporarily and watch the test fail, then put it back and watch the whole suite pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/version.py
- apps/backend/app/main.py
- apps/backend/tests/test_app_version.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/tests/test_health.py:18-24`: a fixture that changes state with `monkeypatch`, yields, then undoes it and resets the cached object.
- `apps/backend/tests/test_app_version.py:26-30`: a `pyproject.toml` written to `tmp_path` with `version = "9.9.9"`.
- `apps/backend/tests/test_app_version.py:18-23`: reading `info.version` from `GET /openapi.json` through `TestClient`.

## Blast radius

None outside the test file: item 3 changes only `apps/backend/tests/test_app_version.py`. The reload replaces `app.main.app` while the test runs. `tests/test_app_info.py:9`, `tests/test_app_title.py:4`, and `tests/test_health.py:7` bind `app` at import, before any test runs, so they keep the original object. The fixture reloads `app.main` after undoing the patch, so a later import of `app.main.app` reads the real file.

## Answered up front

- Unused code: keep
- Tests: `docker compose --project-directory /home/baotdg/source/workspace/ai-food-recommendation run --rm --no-deps -v /home/baotdg/orca/workspaces/ai-food-recommendation/feat-openapi-version-from-package/apps/backend:/app backend uv run pytest`
- Base: `bc13c83`, the head of `main`, which `base-ref.sh` names as `origin/HEAD` in the worktree. The work stays on `feat/openapi-version-from-package` in `/home/baotdg/orca/workspaces/ai-food-recommendation/feat-openapi-version-from-package`.
- Questions the build may raise: Why not `docker compose exec backend uv run pytest`? Answer: the running backend container mounts the main checkout's `apps/backend`, so it would test the other task's code. The one-off container above mounts the worktree's `apps/backend` on `/app` and uses the running `db`.

## Test seams

- `GET /openapi.json` through `TestClient` on the `app` that a reload of `app.main` builds with a patched `PYPROJECT_PATH`. It catches a missing or wrong `version=` argument in `main.py`. It misses a deploy where `pyproject.toml` is not beside `app/`.
- `GET /openapi.json` against the real `pyproject.toml`. It catches a version that differs from the file. It cannot catch a missing `version=` while the file holds `0.1.0`, FastAPI's default.
- `read_project_version` on a file in `tmp_path`. It catches a hardcoded version and a missing-field read that returns a default. It misses how uvicorn reports the failure at startup.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

A deploy that copies only `app/` without `pyproject.toml` fails at startup. No deploy exists yet, and the requirement chose failure over a default. A fixture that forgets to reload `app.main` after the patch would leave `app.main.app` on `9.9.9` for any module imported later in the run.

## Rollback

Revert the commit. The OpenAPI document goes back to FastAPI's default `0.1.0`.
