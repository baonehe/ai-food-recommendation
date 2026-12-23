# Roadmap

Created: 2026-12-18 · Updated: 2026-12-23

The path from the walking skeleton to the MVP in `docs/PRD.md`. Each milestone ends with a pull request from `dev` into `main`, which deploys it.

## Done

Step 1 requirements, Step 1.5 walking skeleton in production, Step 3 technical design, Step 4 project setup. The architecture in arc42 and C4, `docs/architecture/`, accepted by the owner on 2026-12-18.

## Milestones

| # | Milestone | Scope | Done when | New technology | Needs the owner |
| --- | --- | --- | --- | --- | --- |
| M1 | Data | Migrations for `restaurants`, `opening_shifts`, `dishes`, with the new ward and the old district. Import CLI: strict validation, Nominatim geocoding, hiding missing rows | The import passes its tests in CI | `openpyxl`, Nominatim | |
| R1 | Backend restructuring | Move the backend into `domain/`, `application/`, `adapters/`, `entrypoints/` as in `docs/architecture/backend.md` section 9. Ports, unit of work, `bootstrap.py`, `FakeUnitOfWork`, the architecture test. Tests move to `tests/unit/` and `tests/integration/`. Source lines in the wiki and the PRD that point at moved files follow them. No change in behaviour | Every existing test passes in its new folder, and the architecture test passes | None | |
| R2 | Frontend restructuring | Move the frontend into Feature-Sliced Design layers as in `docs/architecture/frontend.md` section 10. The `@` alias, ESLint layer rules, codegen and CI paths, test paths in the wiki. No change in behaviour | Lint, types, tests, build, and the codegen drift check pass in the new folders | None | |
| M2 | Search | About 40 invented test restaurants. `domain/search.py`: three constraint tiers, relaxation caps, overnight hours, distance, ranking. `application/search_tool.py` runs it and records candidates | Safety tests for every constraint pass | None | |
| M3 | Auth and profile | Supabase JWT check, `profiles`, `me`, `saveProfile`, `profileOptions`, `UNAUTHENTICATED`, `PROFILE_REQUIRED`, and the public field `dish` goes behind a token. The page `/dishes/[id]` sends no token, so it changes in the same milestone | A token saves and reads a profile, and another account cannot read it | Supabase Auth, PyJWT | Enable email auth in Supabase |
| M4 | Agent | OpenAI adapter, agent loop, `search_dishes` tool, structured output, ID check, fallback, $5 and 30-per-day limits, chat tables, `agent_turns`, `sendMessage`, `chooseDish`, `history` | Fake-provider tests pass, including hostile outputs. The 28-scenario eval reaches 80% | OpenAI function calling | OpenAI key, model choice from the eval |
| D1 | Restaurant data, a separate task the owner starts | Clean the real sheet into the template, fill missing addresses, hours, and prices from public sources with a source for each value, get coordinates and the new ward from OpenStreetMap, check which restaurants are still open, and import into the local database | The owner approves the cleaned file and the import report | None | Starts it when reminded |
| M5 | Design system, Step 2 | User flows, wireframes, design principles, tokens, shadcn/ui setup | The owner approves tokens and wireframes for the five screens | Tailwind, shadcn/ui | Design decisions |
| M6 | Frontend | Login, onboarding, chat with cards and "Chọn", profile, history, Vietnamese copy in Baozi's voice, also on `/dishes/[id]` | All nine user stories work end to end locally | React Hook Form, Zod | Review the UI |
| M7 | QA, Step 6 | Playwright E2E for the critical flows, accessibility and responsive checks | E2E passes in CI | Playwright | |
| M8 | Production, Step 8 | Production variables, production import, structured logs, AI cost logging, README and known issues | The MVP Definition of Done holds, and two weeks of real use begin | None | Paid Render or accept cold starts. Two weeks of real use |

## Order

```
M1 → R1 ─┬→ M2 ─┐
         │      ├→ M4 ─┐
         └→ M3 ─┘      ├→ M6 → M7 → M8
         R2 → M5 ──────┤
         D1 ───────────┘
```

R1 moves the code M1 wrote, so it follows M1, and M2 and M3 build on its ports and unit of work. M3 does not depend on M2. R2 comes before M5, so shadcn/ui is set up straight into `shared/ui`, and it does not depend on any backend milestone.

M5 is decisions, so its interview runs while M1 to M4 are built, filling the gaps where code waits for the owner. Only M5's setup work waits for R2.

D1 is the owner's separate task. Claude reminds the owner when M4 is done, because M6 needs real restaurants to try the UI and M8 imports them into production.
