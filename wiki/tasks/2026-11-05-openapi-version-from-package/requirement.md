# openapi-version-from-package

> [!SUCCESS] Agreed
> Created `2026-11-05` · Updated `2026-11-05` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

<!-- To pause this task, add a line here that starts with "On hold:" and gives
     the reason. task-list.sh then reports it as on-hold. Delete the line to
     resume. -->

<!-- A task that must wait for other task summaries has one line:
     Blocked by: <task-name>, <task-name>
     task-list.sh keeps it blocked until every named task has summary.md.
     Keep this as text when syncing to Plane. -->

<!-- A task started from a bug in Plane has a line here that starts with
     "Source:" and gives the identifier, such as AIPER-12. Write it as a line
     of its own with nothing after the identifier, because intake-check.sh
     finds the task by that whole line. -->

## What the client asked for

Thêm một feature: tài liệu OpenAPI của backend (/openapi.json, info.version) đang báo version mặc định 0.1.0 của FastAPI, không gắn với package. Cho nó đọc version từ metadata của package backend (pyproject.toml, [project].version), để khi bump version trong pyproject thì OpenAPI đổi theo. Có test.

## What this actually means

The FastAPI app in `apps/backend/app/main.py` passes no `version`, so `GET /openapi.json` reports FastAPI's default `0.1.0` in `info.version`. The app gets its version from `[project].version` in `apps/backend/pyproject.toml`, read with the standard library `tomllib` when the app module loads. Bumping that field changes `info.version` on the next start or reload of the backend.

The installed package metadata cannot be used. `pyproject.toml` has no `[build-system]`, so `uv sync` does not install `backend`, and `importlib.metadata.version("backend")` raises `PackageNotFoundError` in the running backend container.

When the file is missing or has no `[project].version`, the app fails to start with an error. It never falls back to a default version.

## Acceptance criteria

- [ ] `GET /openapi.json` returns `info.version` equal to `[project].version` that a test reads from `apps/backend/pyproject.toml` with `tomllib`. The test holds no version literal, so it still passes after a bump.
- [ ] The function that reads the version, given a temporary `pyproject.toml` whose `[project].version` is `9.9.9`, returns `9.9.9`.
- [ ] The same function, given a `pyproject.toml` with no `[project].version`, raises an error and returns no version. Given a path where no file exists, it raises an error too.
- [ ] With the app's `pyproject.toml` path pointed at a temporary file whose `[project].version` is `9.9.9`, `GET /openapi.json` returns `info.version` `9.9.9`. Removing `version=` from `FastAPI()` in `apps/backend/app/main.py` makes this test fail. The real file's `0.1.0` equals FastAPI's default, so a test against it cannot tell the two apart.
- [ ] `info.title` stays `AI Food Recommendation API`, and the tests in `apps/backend/tests/` pass with `docker compose exec backend uv run pytest`.

## Out of scope

- Exposing the version in the GraphQL `appInfo` query or anywhere else outside the OpenAPI document.
- Changing the current value `0.1.0` in `pyproject.toml`.
- Adding a `[build-system]` or installing `backend` as a package.
- Bumping the version automatically, in CI or on release.

## Open questions

None.

## Questions asked

- Q3: Which branch and checkout? Answer: a new worktree on branch `feat/openapi-version-from-package` from `main`, because the main checkout holds `2026-11-05-loading-status-ellipsis`.
- Q5: The package metadata is not installed. Read it how? Answer: option B, read `[project].version` from `pyproject.toml` with `tomllib`, and change no packaging.
- Q6: What happens when the file or the field is missing? Answer: the app fails to start with an error, with no fallback version.
- Q7: What do the tests measure, and what is out of scope? Answer: an OpenAPI test against the real `pyproject.toml` and a test of the reader on a temporary file holding `9.9.9`; out of scope as listed above.
- Q13: Add a test that fails when `version=` is lost from `main.py`? Answer: yes, before shipping, by pointing the app's `pyproject.toml` path at a temporary file holding `9.9.9`. `bao-coder` raised it in `progress.md` and `bao-reviewer` as a 🟡 in `review.md`.
- Who asked, and what problem: the project owner, so the OpenAPI document reports the package's version instead of FastAPI's default. Source: the request.
- Must it have tests: yes. Source: the request.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, and the request touches no dish, price, profile, or AI rule. `decisions/2026-11-03-use-graphql.md` makes the app API GraphQL and says nothing about the OpenAPI document FastAPI serves, so it does not conflict.
