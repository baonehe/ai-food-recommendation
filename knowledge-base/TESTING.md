# Testing

Created: 2026-11-03 · Updated: 2026-11-03

## What is tested, and at what level

No test exists yet. The levels below are the plan in Step 6 of `AI-Food-Recommendation-Engineering-Playbook.md`.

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

Locally and in GitHub Actions, with the same commands. CI runs lint, type check, tests, and build. Nobody may merge while CI or a required check fails, so nobody can waive one.

Source: `AI-Food-Recommendation-Engineering-Playbook.md`, Step 7 and project-wide rule 6

## Handover checklist

| Step | When | Pass condition | Blocks |
| --- | --- | --- | --- |
| Acceptance criteria | before PR | Every criterion in the requirement is met | yes |
| Lint, type check, tests, build | before PR | All pass | yes |
| Architecture, design system, API contract | before PR | `/b-review` has no open 🔴 finding | yes |
| Tests for new behavior | before PR | Each new behavior has at least one test | yes |
| Secrets | before PR | The diff holds no `.env` file and no key | yes |
| Documentation | before PR | README, API docs, and ADRs are updated where the change touches them | no |

Source: `AI-Food-Recommendation-Engineering-Playbook.md`, Pull Request Checklist

## Performance targets the client agreed to

None agreed. The project does not measure performance.

| Scenario | Target | Agreed where |
| --- | --- | --- |
