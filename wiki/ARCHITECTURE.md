# Architecture

Created: 2026-12-18 · Updated: 2026-12-18

> [!SUMMARY]
> A modular monolith: a Next.js frontend and one FastAPI backend that serves GraphQL. Baozi, the agent, runs inside the backend and sees dishes only through the search service, which enforces every constraint.

## System

```mermaid
flowchart LR
    B[Browser<br/>Next.js on Vercel] -- email, password --> SA[Supabase Auth]
    B -- GraphQL + JWT --> API[FastAPI + Strawberry<br/>on Render]
    API --> SVC[Services]
    SVC --> REPO[Repositories]
    REPO --> DB[(Supabase Postgres)]
    SVC --> AI[app/ai<br/>OpenAI adapter]
    AI --> OAI[OpenAI]
    API -. JWT keys .-> SA
    IMP[Import CLI] --> SVC
    IMP --> NOM[Nominatim]
```

## Backend layers

| Layer | Path | Holds |
| --- | --- | --- |
| GraphQL | `apps/backend/app/graphql/` | Resolvers. They check the token, call one service, and map results and errors. No business logic |
| Services | `apps/backend/app/services/` | Business logic: profile, search, agent, history, limits, import |
| Repositories | `apps/backend/app/repositories/` | All database access, through SQLAlchemy |
| AI | `apps/backend/app/ai/` | The only code that imports OpenAI |
| Migrations | `apps/backend/alembic/versions/` | Every schema change |

Rules from Step 3 of the playbook: no microservices, routers handle transport only, database access only through repositories, the AI provider stays behind its own module, and every schema change is a migration.

## Where safety lives

The agent cannot see the database. Its one tool calls `services/search`, which applies the hard constraints and the relaxation caps from the account's profile. The agent returns dish IDs, the backend drops any ID that search did not return in the session, and cards are built from the database. Safety therefore does not depend on the prompt, and it is tested with a fake provider.

Source: `wiki/decisions/2026-12-18-recommend-through-an-agent.md`

## Design documents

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
