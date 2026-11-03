# Architecture

Created: 2026-11-03 · Updated: 2026-11-03

## How the parts connect

```mermaid
flowchart TD
    FE[Frontend] --> AUTH[Supabase Auth]
    FE --> GQL[GraphQL resolvers]
    GQL --> SVC[Services]
    SVC --> REPO[Repositories]
    SVC --> AI[AI provider]
    AI --> OPENAI[OpenAI API]
    IMPORT[Excel import script] --> REPO
    REPO --> DB[(PostgreSQL)]
```

This Mermaid diagram stands in until archify draws `diagrams/architecture.svg`. Archify is not installed on this machine. `/b-knowledge architecture` redraws it.

## The layers, top to bottom

No folder exists yet. The paths below are the agreed plan.

| Layer | Responsible for | Where it lives in the repo |
| --- | --- | --- |
| Frontend | UI, forms, and server state through GraphQL. No business logic | `apps/frontend/` |
| GraphQL resolvers | Read the input, call a service, shape the response. The GraphQL context checks the Supabase JWT and carries the user id before any resolver runs | `apps/backend/app/graphql/` |
| Services | Business logic: hard filters for allergy and diet, ranking, profile rules | `apps/backend/app/services/` |
| AI provider | OpenAI SDK calls that turn a free-text question into filters and write the friendly explanation | `apps/backend/app/ai/` |
| Repositories | Every database read and write, through SQLAlchemy | `apps/backend/app/repositories/`, models in `apps/backend/app/models/` |
| Excel import script | Reads the Excel file of restaurants, dishes, and prices, and writes it through the repositories | `apps/backend/`, folder not decided |
| Database | Supabase PostgreSQL in production, a Postgres container locally. Alembic changes the schema | `apps/backend/alembic/versions/` |

## Boundaries that must never be crossed, and where one already is

| Boundary | Why it exists | Existing exception, and why |
| --- | --- | --- |
| A GraphQL resolver holds no business logic | Services stay testable without HTTP | None, no code yet |
| Only the repository layer touches the database | Queries live in one place, easy to change and to mock | None, no code yet |
| Only the AI provider layer imports the OpenAI SDK | The provider can be swapped or mocked without touching business logic | None, no code yet |
| A UI component holds no business logic | The backend stays the one source of truth | None, no code yet |
| The schema changes only through an Alembic migration | Every environment reaches the same schema | None, no code yet |
| A dish or price comes only from the database. The LLM picks only from the candidate list, and the service checks every id it returns | An LLM can invent a dish or a price, and a price must be exact | None, no code yet |
| Allergy and diet are hard filters in the service. The LLM never states that a dish is free of an allergen | A dish with the user's allergen must never be recommended | None, no code yet |
| A user reads and writes only their own profile, by the user id from the JWT, never from input | One user must not read or change another user's profile | None, no code yet |

Source: `AI-Food-Recommendation-Engineering-Playbook.md`, Step 3 and project-wide rule 5

## The layer nothing may bypass

The repository layer. Every database read and write goes through it, and no resolver, service, AI provider, or import script code opens a SQLAlchemy session on its own. No code exists yet, so nothing bypasses it today.

Source: `AI-Food-Recommendation-Engineering-Playbook.md`, Step 3 rules

## What has already been verified by the time your code runs

| Already verified | Checked by |
| --- | --- |
| The request has an authenticated user id | The GraphQL context, from the Supabase JWT, before any resolver |
| The input matches the GraphQL schema types | Strawberry, before the resolver runs |
| The AI output matches its Pydantic schema | The AI provider layer, before a service uses it |
| Every dish id in an AI answer is in the candidate list | The service, before the response is built |

## Systems whose outage becomes our incident

| Name | Owner | What we do when it is down |
| --- | --- | --- |
| OpenAI API | OpenAI | Return the backend's filtered and ranked results without the AI part |
| Supabase PostgreSQL | Supabase | Return an error in the shared GraphQL error format |
| Supabase Auth | Supabase | Wait for the provider. Login fails until it recovers |
| Vercel | Vercel | Wait for the provider. There is no fallback hosting |
| Render | Render | Wait for the provider. There is no fallback hosting |

## Related

- [Conventions](CONVENTIONS.md)
- [Scope](SCOPE.md)
