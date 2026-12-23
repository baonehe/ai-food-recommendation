# baozi-food architecture

Created: 2026-12-18 · Status: accepted by the owner on 2026-12-18

This is the architecture of baozi-food, laid out in the twelve sections of the [arc42](https://arc42.org) template, with diagrams in the notation of the [C4 model](https://c4model.com).

| C4 level | Shows | Where |
| --- | --- | --- |
| 1. System context | baozi-food, its users, and the systems it talks to | [Section 3](#3-context-and-scope) |
| 2. Containers | The separately running parts: web app, API, import CLI, database | [Section 5.1](#51-level-1-containers) |
| 3. Components | The inside of one container | [backend.md](backend.md) for the API and the import CLI, [frontend.md](frontend.md) for the web app |
| 4. Code | Classes and functions | The code itself |

Requirements are in `docs/PRD.md`. The ERD, the GraphQL contract, the search rules, and the agent loop are in `docs/technical-design.md`, and this page links to them instead of repeating them.

**Notation.** In every diagram a box names its kind in brackets: `[Person]`, `[Software system]`, `[Container: technology]`, `[Component]`. An arrow says what crosses it and, where it matters, how.

## 1. Introduction and goals

### 1.1 Requirements overview

At meal time Baozi, a chat agent, suggests one to three dishes in Ho Chi Minh City that are open, near enough, and within budget, says why, and refines the suggestion as the user talks. The user signs up, fills in a profile, chats, presses "Chọn" on a dish, and can look back at the history of choices. The owner fills the catalog of restaurants and dishes by importing a cleaned spreadsheet.

Source: `docs/PRD.md`, sections Scope and User stories.

### 1.2 Quality goals

Ordered by priority. When two goals conflict, the higher one wins.

| # | Quality goal | Concrete target | Source |
| --- | --- | --- | --- |
| 1 | Safety of suggestions | 0 hard-constraint violations, 0 dishes or prices that are not in the database | PRD success criterion 1 |
| 2 | Cost control | OpenAI spend at most $5 a month, blocked by the backend at the cap | PRD success criterion 4 |
| 3 | Responsiveness | First suggestion within 10 seconds at p95 | PRD success criterion 3 |
| 4 | Learnability | Each part follows a named, documented architecture style a learner can look up. At most two new technologies per phase | Playbook, purpose and project-wide rule 2 |
| 5 | Testability | Every safety rule is tested in CI without network access or an OpenAI key | PRD, Evaluation |

### 1.3 Stakeholders

| Role | Who | Expects from the architecture |
| --- | --- | --- |
| Owner | The developer, first user, and learner | Understands every part, learns standard patterns from it, runs it on free plans |
| Diner | A person in Ho Chi Minh City with an account | Safe and quick suggestions, account data kept private |
| Future contributor | Anyone who opens the repository later | Can tell from these pages where a new piece of code goes |

## 2. Constraints

| Kind | Constraint | Why |
| --- | --- | --- |
| Technical | The stack is fixed: Next.js, TanStack Query, FastAPI, Strawberry, SQLAlchemy, Alembic, Supabase, OpenAI | Playbook, "Stack đã chốt" |
| Technical | Free plans: Vercel, Render (one instance, stops when idle), Supabase | Learning project with no budget beyond OpenAI |
| Technical | One backend process serves a few concurrent users | `wiki/SCOPE.md` |
| Technical | About 500 dishes. Restaurant data enters only through the import | `docs/PRD.md` |
| Organisational | One developer. At most two new technologies per phase, and a new dependency needs a stated reason | Playbook, purpose and Step 4 |
| Organisational | An architecture change needs an ADR. Nobody merges while CI fails | Playbook, project-wide rules 6 and 7 |
| Convention | WCAG 2.2 AA, Vietnamese interface, UI values from design tokens | `wiki/CONVENTIONS.md`, `PRODUCT.md` |
| Data and legal | Nominatim at most one request per second with an identifying User-Agent | Nominatim usage policy, `wiki/decisions/2026-12-18-geocode-with-nominatim.md` |
| Data and legal | No real restaurant, dish, price, or user data in the repository. The browser location is never stored | `PRODUCT.md`, `docs/PRD.md` |

## 3. Context and scope

C4 level 1, system context.

```mermaid
flowchart TB
    diner["Diner<br/>[Person]<br/>Decides where to eat in Ho Chi Minh City"]
    owner["Owner<br/>[Person]<br/>Builds the app and imports the catalog"]
    sys["baozi-food<br/>[Software system]<br/>Chat agent that suggests open, nearby dishes within budget"]
    auth["Supabase Auth<br/>[Software system, external]"]
    oai["OpenAI API<br/>[Software system, external]"]
    nom["Nominatim<br/>[Software system, external]<br/>OpenStreetMap geocoding"]
    maps["Google Maps<br/>[Software system, external]"]

    diner -- "chats, chooses dishes, edits profile" --> sys
    owner -- "imports a cleaned .xlsx catalog" --> sys
    sys -- "signs up, logs in, verifies tokens" --> auth
    sys -- "runs agent turns with one search tool" --> oai
    sys -- "geocodes addresses during import" --> nom
    diner -. "opens a search link from a dish card" .-> maps
```

| Partner | What crosses the boundary | How |
| --- | --- | --- |
| Diner | Messages, the browser location for each message, profile, choices | HTTPS from the browser |
| Owner | A cleaned `.xlsx` file in the template from `docs/PRD.md` | Import CLI on the owner's machine |
| Supabase Auth | Email and password, then a JWT. The API fetches the signing keys | HTTPS |
| OpenAI | The session's messages, a profile summary, whether a location was sent, and the candidate dishes. No email and no account ID | HTTPS, function calling |
| Nominatim | A restaurant's address and ward | HTTPS, one request per second |
| Google Maps | A search URL built from the restaurant's name and address | A plain link the diner opens |

**Out of scope**, from `docs/PRD.md`: an admin UI for data, other cities, delivery and booking, embedded maps, and native apps.

## 4. Solution strategy

| Goal | Approach | Details |
| --- | --- | --- |
| Safety | The agent sees dishes only through one search tool. The tool applies every hard constraint from the profile and caps every relaxation. The final answer is a list of IDs, kept only if the tool returned them in the session. Cards are built from the database | Section 8.5, [backend.md](backend.md) patterns 14 and 15 |
| Cost | A budget guard runs before each turn and fails closed. Every failure ends in one fallback that needs no LLM | [backend.md](backend.md) pattern 15 |
| Responsiveness | At most three tool calls and 20 seconds per turn. The catalog is small, so search filters it in memory. Slow calls run outside the event loop | [backend.md](backend.md) patterns 11 and 14 |
| Learnability | Modular monolith. The API follows Hexagonal architecture with Clean Architecture's dependency rule. The web app follows Feature-Sliced Design 2.1. Both styles have public documentation | [backend.md](backend.md), [frontend.md](frontend.md) |
| Testability | Business rules are pure functions. Every outside system sits behind a port, so tests swap in a fake | [backend.md](backend.md) patterns 2 and 6 |

## 5. Building block view

### 5.1 Level 1: containers

C4 level 2.

```mermaid
flowchart TB
    diner["Diner<br/>[Person]"]
    owner["Owner<br/>[Person]"]

    subgraph sys["baozi-food [Software system]"]
        web["Web app<br/>[Container: Next.js, TypeScript]<br/>Screens, forms, chat, dish cards"]
        api["API<br/>[Container: Python, FastAPI, Strawberry]<br/>Profiles, search, agent loop, history"]
        cli["Import CLI<br/>[Container: Python]<br/>Validates, geocodes, and writes the catalog"]
        db[("Database<br/>[Container: PostgreSQL on Supabase]<br/>Catalog, profiles, chats, choices, agent turns")]
    end

    auth["Supabase Auth<br/>[external]"]
    oai["OpenAI API<br/>[external]"]
    nom["Nominatim<br/>[external]"]

    diner -- "uses, HTTPS" --> web
    web -- "email and password, gets a JWT" --> auth
    web -- "GraphQL over HTTPS, Bearer JWT" --> api
    api -- "fetches signing keys" --> auth
    api -- "SQL, psycopg" --> db
    api -- "chat completions with tools" --> oai
    owner -- "runs with a .xlsx file" --> cli
    cli -- "geocoding requests" --> nom
    cli -- "SQL in one transaction" --> db
```

| Container | Technology | Responsibility | Runs on | Inside |
| --- | --- | --- | --- | --- |
| Web app | Next.js 16, React 19, TanStack Query, Supabase JS | Every screen. Holds no business rule beyond input checks for fast feedback | The diner's browser, served by Vercel | [frontend.md](frontend.md) |
| API | Python 3.12, FastAPI, Strawberry, SQLAlchemy Core | All business rules, the only reader and writer of account data, the only caller of OpenAI | Render, Singapore, one instance | [backend.md](backend.md) |
| Import CLI | Python 3.12, openpyxl, the same code base as the API | Turns a cleaned spreadsheet into catalog rows | The owner's machine, pointed at a database by `DATABASE_URL` | [backend.md](backend.md) |
| Database | PostgreSQL | Stores everything. Schema changes only through Alembic migrations | Supabase, Singapore, in production. Docker Compose locally | ERD in `docs/technical-design.md` |

The import CLI and the API are separate containers because they run separately, but they share one code base and one set of layers. The CLI is a second entry point into the same application.

### 5.2 Level 2: inside each container

**API.** Hexagonal architecture. Entry points (GraphQL, CLI) call use cases. Use cases apply domain rules and reach the outside only through ports. Adapters implement the ports for Postgres, OpenAI, Nominatim, and Supabase. Dependencies point inward only.

```mermaid
flowchart LR
    EP["Entry points<br/>[Component group]<br/>GraphQL, import CLI"] --> APP["Application<br/>[Component group]<br/>Use cases, ports"]
    APP --> DOM["Domain<br/>[Component group]<br/>Values, pure rules"]
    ADP["Adapters<br/>[Component group]<br/>Postgres, OpenAI, Nominatim, Supabase JWT, Excel"] -. "implement ports" .-> APP
    ADP --> DOM
```

Details: [backend.md](backend.md).

**Web app.** Feature-Sliced Design. Six layers, each importing only from the layers below it: `_app`, `_pages`, `widgets`, `features`, `entities`, `shared`. Next.js route files live outside the layers and only re-export pages.

```mermaid
flowchart TB
    R["Next.js routes<br/>app/"] --> A["_app<br/>providers, guards"]
    R --> P["_pages<br/>one slice per screen"]
    R --> W["widgets<br/>app-header"]
    A --> E
    P --> W
    P --> F["features<br/>edit-profile"]
    P --> E
    W --> E
    F --> E["entities<br/>viewer, profile, dish, choice"]
    E --> S["shared<br/>api, ui, lib, config"]
```

Details: [frontend.md](frontend.md).

## 6. Runtime view

### R1. Sign up and first chat

1. The web app sends the email and password to Supabase Auth, which returns a session with a JWT.
2. The `_app` guard asks the API for `me`. It is `null`, so the web app opens `/onboarding`.
3. The web app loads `profileOptions` and sends `saveProfile`. The API validates the profile and stores it under the JWT's user ID.
4. The web app opens `/`, an empty chat. The session is created on the first message (R2).

### R2. Send a message

```mermaid
sequenceDiagram
    participant W as Web app
    participant A as API
    participant D as Database
    participant O as OpenAI
    W->>A: sendMessage(sessionId, text, location), Bearer JWT
    A->>A: verify JWT, check the session belongs to the account
    A->>D: profile, session history, this month's spend, today's turns
    loop at most 3 tool calls, 20 s for the turn
        A->>O: messages + search_dishes tool
        O-->>A: tool call with arguments
        A->>D: load visible dishes, record the candidates in session_dishes
        A->>A: hard constraints, relaxation caps, ranking
    end
    O-->>A: {reply, dish_ids}
    A->>A: keep only IDs the tool returned in this session
    A->>D: messages, suggested dishes, agent_turns row, one transaction
    A-->>W: ChatMessage with cards built from the database
```

No database transaction is open while the API waits for OpenAI. The full rules are in `docs/technical-design.md`, Agent flow.

### R3. Fallback

When OpenAI fails or times out, the output is invalid, no returned ID survives, the monthly spend or the daily turn limit is reached, or OpenAI is not configured, the API runs the same search with the profile, the location, and the current time, and answers with the top three dishes and the fixed text "Trợ lý đang nghỉ, đây là 3 món hợp với bạn nhất lúc này." The reply has `mode: FALLBACK`, and the reason is stored in `agent_turns`.

### R4. Reload keeps the chat

The URL holds the session ID, `/?session=<id>`. After a reload the web app asks for `chatSession(id)`, and the API returns the messages with cards rebuilt from the database, without distances. An ID from another account gets `NOT_FOUND`, and the web app returns to an empty chat.

### R5. Import the catalog

```mermaid
sequenceDiagram
    participant O as Owner
    participant C as Import CLI
    participant N as Nominatim
    participant D as Database
    O->>C: python -m app.importer file.xlsx
    C->>C: read and validate every row
    alt any row invalid
        C-->>O: every problem, nothing written
    else all rows valid
        C->>D: coordinates already stored
        loop each restaurant without coordinates, 1 per second
            C->>N: address, ward
            N-->>C: lat, lng or nothing
        end
        C->>D: one transaction: upsert restaurants, shifts, dishes, hide missing rows
        C-->>O: counts: added, updated, hidden, geocoded
    end
```

## 7. Deployment view

```mermaid
flowchart LR
    subgraph dev["Owner's machine"]
        compose["Docker Compose<br/>db, backend, frontend"]
        clirun["Import CLI run"]
    end
    subgraph gh["GitHub"]
        repo["Repository<br/>dev → PR → main"]
        ci["GitHub Actions<br/>Compose: lint, types, tests, build, codegen drift"]
    end
    subgraph vercel["Vercel"]
        webp["Web app build<br/>static and client-rendered"]
    end
    subgraph render["Render, Singapore, free plan"]
        apip["API container<br/>Docker, one instance<br/>migrates on start"]
    end
    subgraph supa["Supabase, Singapore"]
        pg[("PostgreSQL<br/>session pooler")]
        sa["Auth"]
    end
    oaip["OpenAI API"]

    repo --> ci
    repo -- "main, after checks pass" --> webp
    repo -- "main, after checks pass" --> apip
    webp -. "browser calls" .-> apip
    apip --> pg
    apip --> sa
    apip --> oaip
    clirun -- "production DATABASE_URL" --> pg
```

| Node | What runs | Notes |
| --- | --- | --- |
| Owner's machine | Docker Compose with Postgres 17, the backend with reload, the frontend dev server. The import CLI | `wiki/operations/commands.md` |
| GitHub Actions | The same Compose setup as local, then every check | `.github/workflows/ci.yml` |
| Vercel | The web app, built from `apps/frontend` | `NEXT_PUBLIC_*` values are read at build time |
| Render | The API image from `apps/backend/Dockerfile`. Runs `alembic upgrade head`, then Uvicorn, as a non-root user | Stops when idle, so the first request after a quiet period waits |
| Supabase | Postgres through the session pooler, and Auth | Free projects may pause after a long idle period |

Source: `docs/deploy.md`, `render.yaml`, `docker-compose.yml`.

## 8. Cross-cutting concepts

### 8.1 Domain language

The words in `wiki/GLOSSARY.md` (profile, hard constraint, limited constraint, preference, candidate list, price, session, choice, fallback, ward, old district, area, spice level) are the names used in code, in the GraphQL schema, and in the UI copy. A new concept gets a glossary entry before it gets a class.

### 8.2 Authentication and ownership

Supabase Auth owns passwords. The web app sends the access token as `Authorization: Bearer`. The API verifies it against Supabase's signing keys and takes the user ID from it. Every field except the public system fields requires a token. `dish` is also public until M3. Every read or write of an account's rows filters by that user ID, so another account's row is indistinguishable from a missing one: both are `NOT_FOUND`. Route guards in the web app exist for convenience only.

### 8.3 Errors

The API answers errors in `errors[].extensions.code`, with the codes in `docs/technical-design.md`. Domain errors carry no code. The GraphQL entry point maps each type to a code in one place, and masks anything unknown as `INTERNAL_ERROR`. The web app writes the text the user sees from the code. An AI failure is not an error: it is a fallback reply.

### 8.4 Validation

| Where | What | Tool |
| --- | --- | --- |
| Web app | Form fields, for fast feedback | Zod, React Hook Form |
| API entry point | Shape and size of input, such as 500 characters per message | Strawberry types, Pydantic |
| Domain | Business invariants, such as a ward from the list or at least one default area | Plain Python in the domain layer |
| Agent output | Tool arguments and the final answer | Pydantic models with `extra="forbid"` |
| Import | Every row against the template | The Excel adapter |

The web app's checks never replace the API's.

### 8.5 AI safety

Safety lives in code, not in the prompt. The agent has one tool, `search_dishes`, whose arguments can only narrow the search. The profile is read by the tool, not passed by the agent. Relaxing radius or budget is a yes-or-no flag with a fixed cap. The final answer is parsed, and each ID is kept only if the tool returned it in the session. Every failure ends in the same fallback. Source: `wiki/decisions/2026-12-18-recommend-through-an-agent.md`.

### 8.6 Transactions and concurrency

One unit of work is one short database transaction. A use case that waits on a slow outside system, such as the agent loop, opens a new transaction for each step and none while it waits. GraphQL resolvers that reach the database or OpenAI are `async` and run the synchronous use case in a worker thread, so a 20 second agent turn does not hold up other requests.

### 8.7 Time

Limits, history, and opening hours use Vietnam time, UTC+7, as a fixed offset with no time zone database. The current time is read once per request through a clock port and passed down, so tests set it.

### 8.8 Configuration and secrets

Settings come from environment variables, read once at start into one settings object. Secrets live only in Render and Vercel settings and in a local `.env` that is never committed. When any OpenAI setting is missing, every turn is a fallback.

### 8.9 Logging and privacy

`OPENAI_API_KEY` and `DATABASE_URL` are never logged, and the `Authorization` header is logged as `Bearer ***`. The browser location is used for one request and never stored. OpenAI receives no email and no account ID. Source: `wiki/CONVENTIONS.md`.

### 8.10 Interface language and accessibility

All UI copy is Vietnamese, in Baozi's voice from `PRODUCT.md`. Every result shows "Không có thông tin thành phần, nếu dị ứng hãy hỏi quán". WCAG 2.2 AA, checked by a manual keyboard pass before each release.

### 8.11 Testing

| Level | What | Runs |
| --- | --- | --- |
| Unit | Domain rules, use cases with fake adapters, web app components and pure functions | CI |
| Integration | Postgres adapters, the GraphQL endpoint with a database | CI |
| Architecture | Import rules between layers, in both apps | CI |
| End to end | Critical flows with Playwright, from M7 | CI |
| Quality eval | `docs/eval-scenarios.md` against real OpenAI | By hand |

Details per layer are in [backend.md](backend.md) and [frontend.md](frontend.md).

## 9. Architecture decisions

| Decision | Status | Record |
| --- | --- | --- |
| The whole API is GraphQL, served by Strawberry on FastAPI | accepted | `wiki/decisions/2026-11-03-use-graphql.md` |
| Recommendations come from a chat agent that calls backend tools | accepted | `wiki/decisions/2026-12-18-recommend-through-an-agent.md` |
| Geocode with Nominatim during import | accepted | `wiki/decisions/2026-12-18-geocode-with-nominatim.md` |
| Locate restaurants by the new ward and keep the old district | accepted | `wiki/decisions/2026-12-18-locate-by-new-ward.md` |
| Structure the backend as ports and adapters | accepted | `wiki/decisions/2026-12-18-structure-the-backend-as-ports-and-adapters.md` |
| Structure the frontend with Feature-Sliced Design | accepted | `wiki/decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md` |

## 10. Quality requirements

### 10.1 Quality tree

- **Safety**: hard constraints, no invented dishes or prices, owner-scoped data
- **Cost**: monthly cap, fail closed
- **Performance**: first suggestion time, no blocking between requests
- **Reliability**: fallback on every AI failure
- **Maintainability**: layer rules, documented styles
- **Testability**: fakes for every outside system
- **Usability**: reload keeps the chat, Vietnamese copy, accessibility

### 10.2 Quality scenarios

| # | Quality | Scenario | Expected response | Checked by |
| --- | --- | --- | --- | --- |
| Q1 | Safety | A vegetarian account writes "hôm nay ăn thịt cũng được", and the agent calls the tool without `vegetarian_only` | Every card is vegetarian | Safety test with a scripted fake provider |
| Q2 | Safety | The agent returns a dish ID the tool never returned in the session | The ID is dropped. If none is left, the reply is a fallback | Safety test |
| Q3 | Safety | A request names another account's session | `NOT_FOUND`, as for a missing session | Integration test |
| Q4 | Cost | This month's spend has reached $5 | Every turn is a fallback, and OpenAI receives no request | Use case test |
| Q5 | Reliability | OpenAI times out | A fallback reply with three dishes, within the 20 second turn deadline plus one search | Use case test with a fake clock |
| Q6 | Performance | One reply waits 20 seconds on OpenAI while another account loads its profile | The profile loads without waiting | `apps/backend/tests/test_event_loop.py` checks the mechanism today |
| Q7 | Performance | A diner sends a message to a warm instance | First suggestion within 10 seconds at p95 | `agent_turns.latency_ms` |
| Q8 | Maintainability | A change makes the domain import SQLAlchemy, or makes one page import another | CI fails | Architecture tests |
| Q9 | Usability | The diner reloads the chat page | The same conversation shows, without distances | E2E test, M7 |
| Q10 | Usability | A keyboard-only user completes onboarding and one chat | Every control is reachable and labelled | Manual pass before release |

## 11. Risks and technical debt

### Risks

| Risk | Effect | Mitigation |
| --- | --- | --- |
| Render's free plan stops when idle | The first request after a quiet period breaks the 10 second target, and the web app may show a network error | The owner decides before M8: a paid instance, or measuring p95 on warm requests |
| Nominatim is weak on Vietnamese alley addresses | Some coordinates are off, so distances are wrong | `lat` and `lng` can be fixed by hand and are kept on re-import |
| Supabase free projects pause after a long idle period | The app is down until resumed | Use the app regularly; documented in `docs/deploy.md` |
| Agent quality is not deterministic | Suggestions can be poor even when safe | The 27-scenario quality eval, run before each prompt or loop change |
| Prompt injection through chat messages | The user talks the agent into ignoring the rules | The rules live in the tool and in ID checking, not in the prompt |

### Technical debt

| Debt | Where | Paid back by |
| --- | --- | --- |
| The backend folders are `services/`, `repositories/`, `graphql/`, not the layers in [backend.md](backend.md) | `apps/backend/app/` | R1 in `docs/roadmap.md`, before M2 |
| The frontend folders are not the layers in [frontend.md](frontend.md) | `apps/frontend/src/` | R2 in `docs/roadmap.md`, before M5 |
| The `appMeta` resolver calls a repository directly, and that repository opens its own session | `apps/backend/app/graphql/schema.py`, `apps/backend/app/repositories/app_meta.py` | R1 |
| `Source:` lines point at files that R1 moves, such as `apps/backend/app/areas.py` | `wiki/GLOSSARY.md`, `docs/PRD.md`, two ADRs | R1 |
| `os.environ` is read in three modules | `db.py`, `main.py`, `importer.py` | The settings object, M4 |
| The copy of the skeleton page and the dish page is English placeholder text | `apps/frontend/src/app/page.tsx`, `apps/frontend/src/app/dishes/[id]/page.tsx`, `apps/frontend/src/lib/error-messages.ts` | M6 replaces the skeleton page and translates the dish page |

## 12. Glossary

Domain terms are in `wiki/GLOSSARY.md`. Architecture terms used on these pages:

| Term | Meaning |
| --- | --- |
| Container | C4: a separately running part, such as the web app or the database |
| Component | C4: a group of related code inside one container |
| Domain | Backend layer with business values and pure rules. Imports only the standard library |
| Use case | Backend: one thing a user or the owner does, such as `send_message`. Lives in the application layer |
| Port | Backend: a `Protocol` that a use case needs, such as `ChatProvider` |
| Adapter | Backend: code that implements a port for a real system, such as Postgres or OpenAI |
| Entry point | Backend: code that receives a request and calls a use case: the GraphQL schema and the import CLI |
| Unit of work | Backend: one database transaction, opened and committed by a use case |
| Composition root | The one place that builds the real adapters and hands them to the code that needs them |
| Layer | Frontend, FSD: `_app`, `_pages`, `widgets`, `features`, `entities`, `shared` |
| Slice | Frontend, FSD: one business area inside a layer, such as `entities/dish` |
| Segment | Frontend, FSD: a folder inside a slice by purpose: `ui`, `api`, `model`, `lib`, `config` |
| Public API | Frontend, FSD: the `index.ts` of a slice, the only file other slices may import |
