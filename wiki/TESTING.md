# Testing

Created: 2026-11-03 · Updated: 2026-12-22

## What is tested, and at what level

Backend tests are in `apps/backend/tests/` and run with Pytest. Frontend tests are in `*.test.ts` and `*.test.tsx` files next to the code, in `apps/frontend/src/app/` and `apps/frontend/src/lib/`, and run with Vitest and Testing Library.

The commands are the `full suite:` line in `operations/commands.md`. Playwright is not set up, and recommendation logic has no suite yet. The table is the plan in Step 6 of `docs/engineering-playbook.md` for those layers.

| Layer or component | Test level |
| --- | --- |
| Backend services and recommendation logic | Unit, with Pytest |
| Backend API and database | Integration, with Pytest |
| Frontend components | Unit and component, with Vitest and Testing Library |
| Critical user flows | End to end, with Playwright |
| Input validation, error handling, AI failure and fallback | Inside the backend unit and integration suites |

## What is deliberately not tested, and why

Real OpenAI calls. Every test mocks the AI provider, because a real call costs money and returns a different answer each run.

## Where the suite runs, and who can waive a failing check

`.github/workflows/ci.yml` runs the `full suite:` line from `operations/commands.md` on pull requests and on pushes to main and dev. The same commands run locally. Nobody may merge while a required check fails. GitHub branch protection on `main` requires the `ci` check, also for admins, and blocks force pushes and deletion.

Source: `.github/workflows/ci.yml`, `docs/deploy.md`, and project-wide rule 6 in `docs/engineering-playbook.md`.

## Handover checklist

| Step | When | Pass condition | Blocks |
| --- | --- | --- | --- |
| Acceptance criteria | before PR | Every criterion in the requirement is met | yes |
| Lint, type check, tests, build | before PR | All pass | yes |
| Architecture, design system, API contract | before PR | `/b-review` has no open 🔴 finding | yes |
| Tests for new behavior | before PR | Each new behavior has at least one test | yes |
| Secrets | before PR | The diff holds no `.env` file and no key | yes |
| Documentation | before PR | README, API docs, and ADRs are updated where the change touches them | no |

Source: `docs/engineering-playbook.md`, Pull Request Checklist

## Performance targets the client agreed to

None agreed. The project does not measure performance.

| Scenario | Target | Agreed where |
| --- | --- | --- |

## Related

- [Commands](operations/commands.md)
- [Conventions](CONVENTIONS.md)
