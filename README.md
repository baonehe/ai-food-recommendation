# baozi-food

Baozi is a chat agent that suggests dishes in Ho Chi Minh City from your profile, location, and the time. It suggests only dishes and prices from the database, and never claims to know what a dish contains.

A learning project. The plan and its steps are in `AI-Food-Recommendation-Engineering-Playbook.md`.

## Run locally

Requires Docker with Compose.

    cp .env.example .env
    docker compose up

The frontend is on http://localhost:3000 and GraphQL on http://localhost:8000/graphql. The first start installs dependencies inside the containers, and the backend applies migrations before it serves.

Check that it works:

    curl -s -X POST http://localhost:8000/graphql -H 'content-type: application/json' -d '{"query":"{ appInfo { dbSchemaVersion } }"}'

## Test and check

With the containers running:

    docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test

`wiki/operations/commands.md` has the lint, type check, build, and migration commands. CI runs all of them on every pull request.

## Workflow

Work on a branch, open a pull request into `main`, and merge only when CI passes. Commit messages follow Conventional Commits. Never commit `.env` or a key.

## Documents

| Topic | Where |
| --- | --- |
| Product | `PRODUCT.md`, `docs/PRD.md` |
| Architecture | `wiki/ARCHITECTURE.md`, `docs/technical-design.md` |
| Decisions | `wiki/decisions/` |
| Eval scenarios | `docs/eval-scenarios.md` |
| Deploy | `docs/deploy.md` |
| Conventions and testing | `wiki/CONVENTIONS.md`, `wiki/TESTING.md` |
