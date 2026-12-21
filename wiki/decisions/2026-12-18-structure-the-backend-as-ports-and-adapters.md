# structure-the-backend-as-ports-and-adapters

Created: 2026-12-18 · Updated: 2026-12-18

| Status | Date | Decision |
| --- | --- | --- |
| accepted | 2026-12-18 | The backend follows Hexagonal architecture with Clean Architecture's dependency rule: domain, application with use cases and ports, adapters, entry points, and one composition root |

## What forced this decision

On 2026-12-18 the owner asked for a standard architecture before more code is written, documented with C4 and arc42, and chose Hexagonal or Clean Architecture for the backend. The current layout, `graphql/`, `services/`, `repositories/`, `ai/`, is layered, but services import concrete repositories, so a business rule cannot be tested without Postgres, and no published style says where new code goes. Project-wide rule 7 of `docs/engineering-playbook.md` requires an ADR for an architecture change.

## Options considered

| Option | Why it was rejected |
| --- | --- |
| Keep the current layers | Services call concrete repositories, so every use case test needs a database. The layout follows no named style a learner can look up |
| Full domain-driven design with aggregates, domain events, and a message bus | Solves concurrency and integration problems this app does not have. A bus and handlers add indirection to requests that are single and synchronous |
| Clean Architecture with all four rings and a DI container | The same dependency rule, with more ceremony: a request and response model and a presenter per use case, and a container library as a new dependency |

## What was chosen

Ports and adapters as in *Architecture Patterns with Python* by Percival and Gregory. `domain/` holds values and pure rules and imports only the standard library. `application/` holds the use cases and the ports they need as `typing.Protocol`, including `UnitOfWork` and the repositories. `adapters/` implements the ports for Postgres, OpenAI, Nominatim, Supabase JWT, and the Excel template. `entrypoints/graphql/` and the import CLI call use cases. `main.py`, `importer.py`, and `bootstrap.py` are the only code that builds adapters. A test reads every module's imports with `ast` and fails when one points outward.

The current code moves in one pull request, R1 in `docs/roadmap.md`, before M2, with no change in behaviour and the same commands. The owner accepted this on 2026-12-18.

Source: `docs/architecture/backend.md`

## What becomes easier now

Use cases and safety rules are tested with in-memory fakes, without a database or network. A different model or provider is a new adapter. The safety rules live in pure functions that are easy to read and test. A learner can follow the book chapter by chapter against the code.

## What becomes harder now

More files and one more step between a resolver and the database. Each port has a protocol, an adapter, and a fake to keep in step; contract tests that run against both the fake and Postgres keep them honest. One restructuring pull request before M2. Until it lands, `wiki/ARCHITECTURE.md` and `docs/technical-design.md` name the new paths while the code still uses the old ones.

## What is now hard to reverse

Once M2 to M4 are built on ports and units of work, folding them back into direct repository calls means rewriting every use case and its tests.

## Related

- [Architecture](../ARCHITECTURE.md)
- [Structure the frontend with Feature-Sliced Design](2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
- [Recommend through an agent](2026-12-18-recommend-through-an-agent.md)
