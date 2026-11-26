# use-graphql

Created: 2026-11-03 · Updated: 2026-11-03

| Status | Date | Decision |
| --- | --- | --- |
| accepted | 2026-11-03 | The whole app API is GraphQL, served by Strawberry on FastAPI |

## What forced this decision

The project exists so its owner can learn, and the owner chose GraphQL as one of the technologies to learn in the first phase. The playbook planned a REST API, so the change needed a decision. Project-wide rule 7 of `AI-Food-Recommendation-Engineering-Playbook.md` requires an ADR for an architecture change.

## Options considered

| Option | Why it was rejected |
| --- | --- |
| REST endpoints in FastAPI, the playbook's original plan | It does not teach GraphQL, which is the reason for the change |
| Supabase's built-in GraphQL (`pg_graphql`) | The frontend would call the database directly and bypass FastAPI and the repository layer, which breaks the boundary in `ARCHITECTURE.md` |

## What was chosen

GraphQL replaces REST for the whole app API. Strawberry serves it from FastAPI, resolvers live in `apps/backend/app/graphql/`, and the frontend calls it through TanStack Query with TypeScript types from GraphQL Code Generator.

## What becomes easier now

A screen asks for exactly the fields it needs in one request. The frontend gets its TypeScript types generated from the schema instead of writing them by hand next to the Pydantic models.

## What becomes harder now

The frontend needs GraphQL Code Generator in its build. A resolver that loads related rows one by one causes N+1 queries, so a list needs a DataLoader. An error comes back with HTTP 200 inside `errors`, so a check on the HTTP status alone misses failures. A cache keyed on the URL does not work, because every query goes to one endpoint.

## What is now hard to reverse

Little yet, because no code exists. Once screens use it, every frontend query and its generated types depend on the GraphQL schema, and a move back to REST rewrites both the resolvers and those queries.

## Related

- [Architecture](../ARCHITECTURE.md)
- [Conventions](../CONVENTIONS.md)
