# Architecture

Created: 2026-12-18 · Updated: 2026-12-18

> [!SUMMARY]
> A modular monolith: a Next.js frontend structured with Feature-Sliced Design, and one FastAPI backend in ports and adapters that serves GraphQL. Baozi, the agent, runs inside the backend and sees dishes only through the search tool, which enforces every constraint.

The full description, in arc42 sections with C4 diagrams, is in `docs/architecture/`. This page is the summary.

## System

```mermaid
flowchart LR
    B[Browser<br/>Next.js on Vercel] -- email, password --> SA[Supabase Auth]
    B -- GraphQL + JWT --> EP[GraphQL entry point<br/>FastAPI + Strawberry on Render]
    EP -. JWT keys .-> SA
    EP --> UC[Use cases]
    IMP[Import CLI] --> UC
    UC --> DOM[Domain rules]
    UC -. port .-> PG[Postgres adapter]
    UC -. port .-> AI[OpenAI adapter]
    UC -. port .-> NA[Nominatim adapter]
    PG --> DB[(Supabase Postgres)]
    AI --> OAI[OpenAI]
    NA --> NOM[Nominatim]
```

## Backend layers

Hexagonal architecture with Clean Architecture's dependency rule: dependencies point inward, from entry points and adapters to the application, and from the application to the domain.

| Layer | Path | Holds |
| --- | --- | --- |
| Domain | `apps/backend/app/domain/` | Values and pure rules: catalog, areas, profile, search, spending, Vietnam time. Standard library only |
| Application | `apps/backend/app/application/` | Use cases, and the ports they need as `Protocol`: unit of work, repositories, chat provider, geocoder, token verifier, clock |
| Adapters | `apps/backend/app/adapters/` | Postgres through SQLAlchemy Core, OpenAI (the only `openai` import), Nominatim, Supabase JWT, the Excel template |
| Entry points | `apps/backend/app/entrypoints/graphql/`, `apps/backend/app/importer.py` | Resolvers check the token, call one use case, and map results and errors. No business logic |
| Composition root | `apps/backend/app/main.py`, `importer.py`, `bootstrap.py` | The only code that builds adapters |
| Migrations | `apps/backend/alembic/versions/` | Every schema change |

Source: `docs/architecture/backend.md`

## Frontend layers

Feature-Sliced Design 2.1. A layer imports only from the layers below it, and a slice only through its `index.ts`.

| Layer | Path | Holds |
| --- | --- | --- |
| Routes | `apps/frontend/app/` | Next.js route files that re-export a page or compose a layout |
| `_app` | `apps/frontend/src/_app/` | Providers, the QueryClient policy, `AuthGate`, `ProfileGate` |
| `_pages` | `apps/frontend/src/_pages/` | One slice per screen: login, signup, onboarding, chat, profile, history |
| `widgets` | `apps/frontend/src/widgets/` | `app-header` |
| `features` | `apps/frontend/src/features/` | `edit-profile` |
| `entities` | `apps/frontend/src/entities/` | `viewer`, `profile`, `dish`, `choice` |
| `shared` | `apps/frontend/src/shared/` | API gateway, generated GraphQL types, shadcn/ui, utilities, config |

Source: `docs/architecture/frontend.md`

## Where the code is today

The code moves into these layers in R1 (backend) and R2 (frontend) of `docs/roadmap.md`. Until then the backend uses `graphql/`, `services/`, and `repositories/`, and the frontend uses `src/app/` and `src/lib/`. Each architecture page has a table from each current file to its new place.

Rules from Step 3 of the playbook still hold: no microservices, entry points handle transport only, database access only through repositories, the AI provider stays behind its own adapter, and every schema change is a migration.

## Where safety lives

The agent cannot see the database. Its one tool, `application/search_tool`, reads the account's profile and runs the rules in `domain/search`, which apply the hard constraints and the relaxation caps. The agent returns dish IDs, the backend drops any ID the tool did not return in the session, and cards are built from the database. Safety therefore does not depend on the prompt, and it is tested with a fake provider.

Source: `wiki/decisions/2026-12-18-recommend-through-an-agent.md`

## Design documents

- Full architecture in arc42 sections with C4 diagrams: `docs/architecture/README.md`
- Backend components, layers, and design patterns: `docs/architecture/backend.md`
- Frontend components, layers, and design patterns: `docs/architecture/frontend.md`
- Requirements: `docs/PRD.md`
- ERD, GraphQL contract, error codes, search, agent flow, import: `docs/technical-design.md`
- Eval scenarios: `docs/eval-scenarios.md`
- Deployment: `docs/deploy.md`

## Related

- [Conventions](CONVENTIONS.md)
- [Glossary](GLOSSARY.md)
- [Use GraphQL](decisions/2026-11-03-use-graphql.md)
- [Recommend through an agent](decisions/2026-12-18-recommend-through-an-agent.md)
- [Geocode with Nominatim](decisions/2026-12-18-geocode-with-nominatim.md)
- [Locate by new ward](decisions/2026-12-18-locate-by-new-ward.md)
- [Structure the backend as ports and adapters](decisions/2026-12-18-structure-the-backend-as-ports-and-adapters.md)
- [Structure the frontend with Feature-Sliced Design](decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
