# Commands

Created: 2026-11-03 · Updated: 2026-11-03

## The command that starts the app locally, and the port it binds

None yet. The repository has no app code on 2026-11-03. The playbook plans Docker Compose for local development (Step 4).

    command: none yet
    port: none yet

## The command for the full suite, and for a single file or test

None yet. No test exists. The planned runners are Pytest, Vitest, and Playwright.

    full suite: docker compose exec backend uv run pytest
    single file or test: docker compose exec backend uv run pytest tests/test_app_info.py

## The command for a production build, and where the output lands

None yet. The playbook plans Vercel for the frontend and a backend container on Render (Step 7).

    command: none yet
    output path: none yet

## The commands to apply pending migrations and to create a new one

None yet. The playbook plans Alembic (Stack section).

    apply pending: none yet
    create new: none yet

## The command to check lint, and the one that auto-fixes

None yet. No linter is configured, so the stop gate runs no lint check.

    check: none
    auto-fix (or "none"): none
