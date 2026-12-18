# Roadmap

Created: 2026-12-18 · Updated: 2026-12-18

The path from the walking skeleton to the MVP in `docs/PRD.md`. Each milestone ends with a pull request from `dev` into `main`, which deploys it.

## Done

Step 1 requirements, Step 1.5 walking skeleton in production, Step 3 technical design, Step 4 project setup.

## Milestones

| # | Milestone | Scope | Done when | New technology | Needs the owner |
| --- | --- | --- | --- | --- | --- |
| M1 | Data | Migrations for `restaurants`, `opening_shifts`, `dishes`. Import CLI: strict validation, Nominatim geocoding, hiding missing rows | The cleaned real sheet imports into the local database with a report | `openpyxl`, Nominatim | Approve the cleaned sheet |
| M2 | Search | About 40 invented test restaurants. `services/search`: three constraint tiers, relaxation caps, overnight hours, distance, ranking | Safety tests for every constraint pass | None | |
| M3 | Auth and profile | Supabase JWT check, `profiles`, `me`, `saveProfile`, `profileOptions`, `UNAUTHENTICATED`, `PROFILE_REQUIRED` | A token saves and reads a profile, and another account cannot read it | Supabase Auth, PyJWT | Enable email auth in Supabase |
| M4 | Agent | OpenAI adapter, agent loop, `search_dishes` tool, structured output, ID check, fallback, $5 and 30-per-day limits, chat tables, `agent_turns`, `sendMessage`, `chooseDish`, `history` | Fake-provider tests pass, including hostile outputs. The 27-scenario eval reaches 80% | OpenAI function calling | OpenAI key, model choice from the eval |
| M5 | Design system, Step 2 | User flows, wireframes, design principles, tokens, shadcn/ui setup | The owner approves tokens and wireframes for the five screens | Tailwind, shadcn/ui | Design decisions |
| M6 | Frontend | Login, onboarding, chat with cards and "Chọn", profile, history, Vietnamese copy in Baozi's voice | All nine user stories work end to end locally | React Hook Form, Zod | Review the UI |
| M7 | QA, Step 6 | Playwright E2E for the critical flows, accessibility and responsive checks | E2E passes in CI | Playwright | |
| M8 | Production, Steps 7 and 8 | Production variables, production import, structured logs, AI cost logging, README and known issues | The MVP Definition of Done holds, and two weeks of real use begin | None | Paid Render or accept cold starts. Two weeks of real use |

## Order

```
M1 → M2 ─┐
         ├→ M4 ─┐
    M3 ──┘      ├→ M6 → M7 → M8
    M5 ─────────┘
```

M5 is decisions, so its interview runs while M1 to M4 are built, filling the gaps where code waits for the owner. M3 does not depend on M1 or M2.
