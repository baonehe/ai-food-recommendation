# Backend architecture

Created: 2026-12-18 · Status: accepted by the owner on 2026-12-18

C4 level 3 for two containers that share one code base in `apps/backend/`: the **API** and the **Import CLI**. It is section 5, level 2, of the arc42 description in [README.md](README.md). The data model and the GraphQL contract are in `docs/technical-design.md`.

The decision behind this page is `wiki/decisions/2026-12-18-structure-the-backend-as-ports-and-adapters.md`.

**References.** The style combines three published sources. Each pattern below names the one it comes from.

| Source | What this page takes from it |
| --- | --- |
| Alistair Cockburn, *Hexagonal Architecture* (2005) | Ports, adapters, driving and driven sides |
| Robert C. Martin, *Clean Architecture* (2017) | The dependency rule, use cases, the Main component as composition root |
| Harry Percival and Bob Gregory, *Architecture Patterns with Python* (2020), free at cosmicpython.com | Repository, Unit of Work, service layer, fakes for tests, in Python |

**Status labels.** Paths on this page are the target layout. **now** means it already works in the code, under the current paths listed in [section 9](#9-restructuring-from-the-current-layout). **restructuring** means the restructuring pull request in section 9 brings it in. A milestone such as **M3** comes from `docs/roadmap.md`.

## 1. Style

```mermaid
flowchart TB
    subgraph EP["Entry points (driving adapters)"]
        GQL["GraphQL<br/>entrypoints/graphql"]
        CLI["Import CLI<br/>importer.py"]
    end
    subgraph APP["Application"]
        UC["Use cases"]
        PORTS["Ports (Protocols)"]
    end
    subgraph DOM["Domain"]
        VAL["Values and pure rules"]
    end
    subgraph AD["Driven adapters"]
        PG["Postgres"]
        OAI["OpenAI"]
        NOM["Nominatim"]
        JWT["Supabase JWT"]
        XLS["Excel sheet"]
    end
    MAIN["Composition root<br/>main.py, importer.py, bootstrap.py"]

    GQL --> UC
    CLI --> UC
    UC --> PORTS
    UC --> VAL
    PG -. implements .-> PORTS
    OAI -. implements .-> PORTS
    NOM -. implements .-> PORTS
    JWT -. implements .-> PORTS
    AD --> VAL
    MAIN --> EP
    MAIN --> AD
```

Four rules make it Hexagonal with Clean Architecture's dependency rule:

1. **Dependencies point inward.** Entry points and adapters depend on the application. The application depends on the domain. Nothing inside knows what is outside.
2. **The domain is pure.** Business values and rules, standard library only: no database, no clock, no network.
3. **The application owns its ports.** A use case says what it needs as a `typing.Protocol` in `application/ports.py`. An adapter implements it. The use case never imports the adapter.
4. **One place wires everything.** `main.py` for the API and `importer.py` for the CLI are the composition roots, the Main component in Clean Architecture's terms. They read settings through `bootstrap.py`, build the real adapters, and hand them to the entry points.

**Driving and driven.** Entry points drive the application: a request comes in through them. Adapters are driven by it: the application calls out through them. Both are outside the hexagon.

## 2. Folder structure

```
apps/backend/app/
  main.py                    API composition root: FastAPI app, GraphQL router           now
  importer.py                CLI composition root and CLI entry point                    now
  bootstrap.py               Settings to adapters: engine, unit of work factory, provider restructuring
  settings.py                Settings, read once from the environment                    M4
  version.py                 Reads the version from pyproject.toml                       now
  domain/
    catalog.py               Restaurant, Dish, Shift, WriteCounts, dish types, styles    now
    areas.py                 The 168 wards, old districts, area matching                 now
    profile.py               Profile, ProfileDraft, validate_profile                     M3
    search.py                SearchQuery, Candidate, filter_and_rank                     M2
    chat.py                  ChatSession, Message, Reply, ReplyMode, FallbackReason      M4
    spending.py              Turn cost, monthly cap, daily turn limit                    M4
    vn_time.py               UTC+7 offset, start of day and month, minute of day         M4
    errors.py                DomainError, ProfileRequired, NotFound, InvalidInput        M3
  application/
    ports.py                 UnitOfWork, repositories, Geocoder                          restructuring
                             ChatProvider, TokenVerifier, Clock                          M3, M4
    errors.py                StorageUnavailable                                          restructuring
    app_info.py              get_schema_version                                          now
    catalog_import.py        resolve_coordinates, import_catalog                         now
    profile.py               get_profile, save_profile, profile_options                  M3
    chat.py                  start_session, get_session, choose_dish                     M4
    search_tool.py           SearchToolArgs, run_search, the tool's schema               M4
    agent.py                 send_message: limits, loop, validation, fallback            M4
    history.py               list_choices, delete_choice, delete_all_choices             M4
  adapters/
    postgres/
      engine.py              get_engine                                                  now
      tables.py              Every SQLAlchemy Core Table, one MetaData                   now
      unit_of_work.py        PostgresUnitOfWork                                          restructuring
      catalog.py, app_meta.py                                                            now
      profiles.py, chats.py, choices.py, agent_turns.py                                  M3, M4
    excel/catalog_sheet.py   read_workbook, parse_sheet                                  now
    nominatim.py             NominatimGeocoder                                           now
    openai_provider.py       OpenAIProvider, the only module importing openai            M4
    supabase_jwt.py          SupabaseTokenVerifier                                       M3
    system_clock.py          SystemClock                                                 M4
  entrypoints/
    graphql/
      schema.py              Schema with every resolver module                           now
      errors.py              CodedErrors: exception type to error code                   now
      context.py             Request context: dependencies, then the user ID in M3       restructuring
      permissions.py         IsAuthenticated                                             M3
      types.py               Strawberry types and inputs                                 M3
      mappers.py             Domain values to Strawberry types and back                  M3
      resolvers/             system.py, profile.py, chat.py, history.py                  now, M3, M4
apps/backend/tests/
  unit/domain/, unit/application/                                                        now in part
  integration/adapters/, integration/entrypoints/                                        now in part
  fakes.py                   FakeUnitOfWork, then ScriptedProvider, FakeClock in M4      restructuring
  test_architecture.py       The dependency rule in section 3                            restructuring
```

## 3. Dependency rule

| Package | May import | Must not import |
| --- | --- | --- |
| `app.domain` | The standard library | Any other `app` package, any third-party package |
| `app.application` | `app.domain`, the standard library, `pydantic` | `app.adapters`, `app.entrypoints`, `sqlalchemy`, `openai`, `openpyxl`, `strawberry`, `fastapi` |
| `app.adapters.*` | `app.domain`, `app.application`, its own library | `app.entrypoints`, another adapter |
| `app.entrypoints` | `app.application`, `app.domain`, `app.version`, `strawberry`, `fastapi`, `pydantic` | `app.adapters`, `sqlalchemy`, `openai`, `openpyxl` |
| `main.py`, `importer.py`, `bootstrap.py`, `settings.py` | Everything | |

`pydantic` is allowed in the application because the agent parses untrusted LLM output there (pattern 14). It is a validation library, not a framework.

**Enforcement.** `tests/test_architecture.py` parses every module under `app/` with the standard library's `ast`, collects its imports, and fails when one breaks the table. It needs no new dependency. `import-linter` does the same with a config file, and is the upgrade if the test grows hard to read.

## 4. Components

C4 level 3, for the API container. The import CLI uses the same components on the left of the dashed line.

```mermaid
flowchart LR
    web["Web app<br/>[Container]"]
    owner["Owner<br/>[Person]"]

    subgraph api["API and Import CLI [Containers]"]
        gql["GraphQL schema<br/>[Component: Strawberry]"]
        ctx["Auth context and permission<br/>[Component]"]
        cli["Import CLI<br/>[Component: argparse]"]
        ucp["Profile use cases<br/>[Component]"]
        ucc["Chat and history use cases<br/>[Component]"]
        uca["Agent use case<br/>[Component]"]
        uci["Import use case<br/>[Component]"]
        dom["Domain rules<br/>[Component]<br/>search, spending, profile, catalog"]
        pg["Postgres adapter<br/>[Component: SQLAlchemy Core]"]
        oa["OpenAI adapter<br/>[Component]"]
        jw["Supabase JWT adapter<br/>[Component: PyJWT]"]
        nm["Nominatim adapter<br/>[Component]"]
        xl["Excel adapter<br/>[Component: openpyxl]"]
    end

    db[("Database")]
    oai["OpenAI API"]
    sa["Supabase Auth"]
    nom["Nominatim"]

    web --> gql
    gql --> ctx
    ctx --> jw
    gql --> ucp
    gql --> ucc
    gql --> uca
    owner --> cli
    cli --> xl
    cli --> uci
    ucp --> dom
    ucc --> dom
    uca --> dom
    uci --> dom
    ucp --> pg
    ucc --> pg
    uca --> pg
    uca --> oa
    uci --> pg
    uci --> nm
    pg --> db
    oa --> oai
    jw --> sa
    nm --> nom
```

An arrow from a use case to an adapter means "calls through a port". In code the use case sees only the `Protocol`.

### Use cases

| Use case | Called by | Ports | Domain rules | Raises | When |
| --- | --- | --- | --- | --- | --- |
| `get_schema_version` | `appInfo` | `UnitOfWork` | | `LookupError` when missing | now, through the port from the restructuring |
| `resolve_coordinates`, `import_catalog` | Import CLI | `UnitOfWork`, `Geocoder` | `catalog` | | now, `import_catalog` from the restructuring |
| `get_profile`, `save_profile`, `profile_options` | `me`, `saveProfile`, `profileOptions` | `UnitOfWork` | `profile`, `areas`, `catalog` | `InvalidInput` | M3 |
| `start_session`, `get_session` | `startChatSession`, `chatSession` | `UnitOfWork`, `Clock` | `chat` | `ProfileRequired`, `NotFound` | M4 |
| `send_message` | `sendMessage` | `UnitOfWork`, `ChatProvider`, `Clock` | `search`, `spending`, `vn_time`, `chat` | `ProfileRequired`, `NotFound`, `InvalidInput` | M4 |
| `choose_dish` | `chooseDish` | `UnitOfWork`, `Clock` | `chat` | `NotFound`, `InvalidInput` when not suggested | M4 |
| `list_choices`, `delete_choice`, `delete_all_choices` | `history`, `deleteChoice`, `deleteAllChoices` | `UnitOfWork` | | `NotFound` | M4 |

### Ports

| Port | What it offers | Adapter | Test double |
| --- | --- | --- | --- |
| `UnitOfWork` | `with uow:` opens a transaction, `uow.commit()`, and the repositories below as attributes | `PostgresUnitOfWork` | `FakeUnitOfWork` |
| `CatalogRepository` | `load_visible_dishes()`, `load_cards(ids)`, `stored_coordinates()`, `write_catalog(items)` | `adapters/postgres/catalog.py` | in-memory |
| `ProfileRepository` | `get(user_id)`, `save(user_id, profile)` | `adapters/postgres/profiles.py` | in-memory |
| `ChatRepository` | `create_session(user_id)`, `get_session(user_id, id)`, `add_messages(...)`, `record_candidates(session_id, ids)`, `returned_ids(session_id)`, `mark_suggested(session_id, ids)` | `adapters/postgres/chats.py` | in-memory |
| `ChoiceRepository` | `add(...)`, `list(user_id)`, `delete(user_id, id)`, `delete_all(user_id)`, `recent(user_id, since)` | `adapters/postgres/choices.py` | in-memory |
| `AgentTurnRepository` | `add(turn)`, `month_cost(since)`, `agent_turns(user_id, since)` | `adapters/postgres/agent_turns.py` | in-memory |
| `AppMetaRepository` | `get_value(key)` | `adapters/postgres/app_meta.py` | in-memory |
| `ChatProvider` | `complete(messages, tools, timeout_s)` returns a tool call or a final answer with token counts | `OpenAIProvider` | `ScriptedProvider` |
| `Geocoder` | `(address, ward)` returns coordinates or `None` | `NominatimGeocoder` | a plain function |
| `TokenVerifier` | `verify(token)` returns a user ID or `None` | `SupabaseTokenVerifier` | a verifier with a test key |
| `Clock` | `now()` in UTC, `monotonic()` | `SystemClock` | `FakeClock` |

The monthly cap counts every account's spend, because it is one OpenAI bill. The daily limit counts one account's turns.

## 5. Runtime: `sendMessage` through the components

```mermaid
sequenceDiagram
    participant R as entrypoints/graphql
    participant C as context + IsAuthenticated
    participant U as application/agent
    participant T as application/search_tool
    participant D as domain
    participant W as PostgresUnitOfWork
    participant P as OpenAIProvider
    R->>C: build context from Authorization
    C-->>R: user ID, or UNAUTHENTICATED and stop
    R->>U: await to_thread(send_message, uow, provider, clock, request)
    U->>W: with uow: profile, session, spend, turns
    U->>D: within limits?
    loop at most 3 tool calls, 20 s
        U->>P: complete(messages, tools)
        P-->>U: ToolCall
        U->>T: run_search(uow, args)
        T->>W: with uow: load dishes, record candidates, commit
        T->>D: filter_and_rank
    end
    P-->>U: FinalAnswer
    U->>D: keep IDs the tool returned
    U->>W: with uow: messages, suggested, agent turn, commit
    U-->>R: Reply
    R-->>R: map to ChatMessage
```

## 6. Design patterns

Grouped by layer. Each says where it comes from, whether it works now, the problem it solves, and its shape.

### Domain

#### 1. Domain values · Clean Architecture's entities, cosmicpython chapter 1 · now

**Problem.** A dict passed through parsing, geocoding, and writing can be changed by any step, and a typo in a key shows up only at runtime.

**Shape.** Business data is `@dataclass(frozen=True)` with tuples, not lists. A step that changes a value returns a new one with `dataclasses.replace`. Closed lists (wards, old districts, dish types, styles) are tuples in the domain, served to the web app by `profileOptions`; adding a value is a code change, not a migration.

```python
@dataclass(frozen=True)
class Shift:
    opens_min: int
    closes_min: int
```

Source today: `apps/backend/app/catalog.py`, `apps/backend/app/areas.py`.

#### 2. Functional core, imperative shell · Gary Bernhardt, *Boundaries* (2012) · now for the import, M2 for search

**Problem.** Search holds every safety rule. If it reads the database or the clock itself, each rule needs a database to test, and overnight shifts need the real time of day.

**Shape.** The rule is a pure function in the domain. The use case is the shell: it loads data through ports, reads the clock, calls the rule, and writes the result.

```python
def filter_and_rank(
    dishes: Sequence[CatalogDish],
    profile: Profile,
    query: SearchQuery,
    now: datetime,
    recent_choices: Sequence[RecentChoice],
) -> SearchResult: ...
```

**Rule.** Nothing in `domain/` reads the clock, the environment, or the network. The import already works this way: `parse_sheet` and `resolve_coordinates` are pure, and `importer.py` is the shell.

### Application

#### 3. Use case · Clean Architecture's use cases, cosmicpython's service layer · now for import, M3 onward

**Problem.** When resolvers hold the steps of an operation, the CLI and the API cannot share them, and the steps cannot be tested without HTTP.

**Shape.** One function per thing a user or the owner does, in `application/`. It takes its ports as arguments and plain values as input, and returns domain values. It never sees a GraphQL type or a SQL row.

```python
def save_profile(uow: UnitOfWork, user_id: UUID, draft: ProfileDraft) -> Profile:
    profile = validate_profile(draft)
    with uow:
        uow.profiles.save(user_id, profile)
        uow.commit()
    return profile
```

#### 4. Unit of Work · Martin Fowler, *PoEAA* (2002), cosmicpython chapter 6 · restructuring

**Problem.** Several writes must succeed or fail together. The agent waits up to 20 seconds on OpenAI, and a transaction held open across that wait holds a pool connection and its locks.

**Shape.** `UnitOfWork` is a port. Each `with uow:` block opens one transaction, and the repositories inside it share that transaction. Nothing is saved unless the block calls `uow.commit()`; leaving the block rolls back the rest. A use case that waits on something slow uses several short blocks and none during the wait.

```python
class PostgresUnitOfWork:
    def __init__(self, engine: Engine) -> None:
        self._engine = engine

    def __enter__(self) -> Self:
        self._connection = self._engine.connect()
        self._transaction = self._connection.begin()
        self.catalog = PostgresCatalogRepository(self._connection)
        self.profiles = PostgresProfileRepository(self._connection)
        return self

    def __exit__(self, *exc: object) -> None:
        if self._transaction.is_active:
            self._transaction.rollback()
        self._connection.close()

    def commit(self) -> None:
        self._transaction.commit()
```

**Rules.**
- A unit of work object is never shared between requests. Each request gets a new one from the factory in the dependencies, because two worker threads entering the same object would share one connection.
- `__exit__` turns `sqlalchemy.exc.OperationalError` into `application.errors.StorageUnavailable`, so no layer above the adapter imports SQLAlchemy.

The import already uses one transaction for the whole write, through `engine.begin()` in `importer.py`.

#### 5. Repository · Eric Evans, *Domain-Driven Design* (2003), cosmicpython chapter 2 · now as functions, classes in the restructuring

**Problem.** SQL spread across use cases hides which queries exist, and makes the ownership check easy to forget.

**Shape.** A `Protocol` in `application/ports.py` per group of tables, and a Postgres class that implements it with SQLAlchemy Core. The class receives the connection from the unit of work. It returns domain values, never a `Row`.

```python
class CatalogRepository(Protocol):
    def stored_coordinates(self) -> dict[str, Coordinates]: ...
    def write_catalog(self, items: Sequence[Restaurant]) -> WriteCounts: ...
```

**Rules.**
- **Owner-scoped queries.** Every method that touches an account's rows takes `user_id` and filters by it. There is no `get_session(id)`, only `get_session(user_id, id)`. That is how `NOT_FOUND` covers both "missing" and "someone else's".
- **No N+1.** Search loads every visible dish in one query. Cards are loaded by an ID list in one query.
- Tables are defined once, in `adapters/postgres/tables.py`. Migrations stay hand-written in Alembic.

Today the catalog repository is a module of functions that take a `Connection`. Source: `apps/backend/app/repositories/catalog.py`.

#### 6. Ports for outside systems · Hexagonal Architecture · now for geocoding, M3 and M4 for the rest

**Problem.** OpenAI, Nominatim, Supabase, and the clock are slow, cost money, or change between runs. A use case that imports them cannot be tested and cannot switch provider.

**Shape.** The use case names what it needs as a `Protocol`, using types the backend owns, so no OpenAI or HTTP type leaks in.

```python
class ChatProvider(Protocol):
    def complete(
        self, messages: Sequence[Message], tools: Sequence[ToolSpec], timeout_s: float
    ) -> Completion: ...


class Clock(Protocol):
    def now(self) -> datetime: ...
    def monotonic(self) -> float: ...
```

`Completion` holds either a `ToolCall(id, name, arguments_json)` or a `FinalAnswer(content_json)`, plus `input_tokens`, `output_tokens`, and `model`. A `Protocol` rather than an ABC, so a fake needs no base class and mypy still checks it matches.

Source today: the `Geocoder` protocol in `apps/backend/app/geocoding.py`.

### Driven adapters

#### 7. Anti-corruption layer · Domain-Driven Design · now for the sheet, M4 for OpenAI

**Problem.** Outside formats change on their own schedule: the import template uses Vietnamese column names and "co"/"khong", and OpenAI's message objects change between SDK versions. If those shapes reach the use cases, a vendor change becomes a business-logic change.

**Shape.** The adapter is the only code that knows the outside format, and it translates both ways at the edge.
- `adapters/excel/catalog_sheet.py` turns rows into `Restaurant` values and a list of `RowError`, and validates against the domain's lists.
- `adapters/openai_provider.py` turns `Message` and `ToolSpec` into OpenAI's request, and OpenAI's response into a `Completion`. It also measures latency and maps every OpenAI exception to one `ProviderFailed`.

Source today: `apps/backend/app/services/catalog_rows.py`.

### Entry points

#### 8. Mapper at the GraphQL boundary · PoEAA's Data Transfer Object · M3

**Problem.** If a domain value is also the Strawberry type, renaming a GraphQL field changes the domain, and the domain imports `strawberry`.

**Shape.** `entrypoints/graphql/types.py` holds the Strawberry types. `mappers.py` holds one function per type, such as `to_dish_card(card: Card) -> DishCard`, and the reverse for inputs, such as `ProfileInput` to `ProfileDraft`.

#### 9. Error translation at one boundary · Clean Architecture · now in part, completed in the restructuring

**Problem.** Today each resolver that touches the database catches `OperationalError` itself. With fifteen resolvers that is fifteen copies, and one forgotten copy leaks a database message or a wrong code.

**Shape.** The domain and the application raise their own exception types, which carry no transport code. One table in `entrypoints/graphql/errors.py` maps a type to a code, and `CodedErrors` applies it to every error. Anything not in the table becomes `INTERNAL_ERROR` with a masked message. Resolvers contain no `try`.

```python
ERROR_CODES: dict[type[Exception], str] = {
    ProfileRequired: "PROFILE_REQUIRED",
    NotFound: "NOT_FOUND",
    InvalidInput: "BAD_REQUEST",
    StorageUnavailable: "DATABASE_UNAVAILABLE",
}
```

`UNAUTHENTICATED` comes from the permission class (pattern 10), which sets the code itself. An AI failure is not an error but a fallback reply (pattern 15).

Source today: `CodedErrors` in `apps/backend/app/graphql/schema.py`.

#### 10. Authentication context and permission · Strawberry's permission classes · M3

**Problem.** Checking the token in every resolver repeats code, and a forgotten check is a data leak.

**Shape.**
- `context.py` reads `Authorization: Bearer`, calls the `TokenVerifier` port, and sets `user_id` or `None`. A bad token gives `None`, not an exception, so public fields such as `health` still work.
- `permissions.py` has `IsAuthenticated` with `error_extensions = {"code": "UNAUTHENTICATED"}`.
- Every field except the public system fields declares `permission_classes=[IsAuthenticated]`. A test lists the schema's fields and fails when a new one lacks it. `dish` is public until M3.

`SupabaseTokenVerifier` wraps one shared `PyJWKClient`, which caches the signing keys, so most requests do not call Supabase.

#### 11. Async entry point, synchronous core in a thread · now

**Problem.** Strawberry's FastAPI router runs the schema with `await schema.execute` and calls a plain `def` resolver directly on the event loop. A resolver that waits 20 seconds for OpenAI would stop every other request for those 20 seconds. Checked in strawberry-graphql 0.339.1.

**Shape.** Use cases, repositories, and adapters stay synchronous, which keeps SQLAlchemy and the tests simple. A resolver that reaches the database or OpenAI is `async def` and runs the use case in a worker thread. `dish` does this today, with its repository read.

```python
@strawberry.mutation(permission_classes=[IsAuthenticated])
async def send_message(self, info: Info[Context, None], input: SendMessageInput) -> ChatMessage:
    deps = info.context.deps
    reply = await asyncio.to_thread(
        agent.send_message, deps.new_uow(), deps.provider, deps.clock, to_request(info, input)
    )
    return to_chat_message(reply)
```

`appInfo` and `appMeta` already work this way. Source: `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_event_loop.py`.

**The query document.** Strawberry also validates and executes the query document on the event loop, before and around every resolver, so the cost of both must be bounded. The default `MaxIntrospectionDepthRule` of graphql-core 3.3.1 doubles its work at each level of nested fragments. An introspection query that repeats aliases does the same during execution. One anonymous request of about 1 KB could block every other request, `health` included.

The schema extension `IntrospectionOffByDefault` removes that rule and refuses introspection with `BAD_REQUEST`, unless `GRAPHQL_INTROSPECTION` is `on`. The refusal runs alone, before the other validation rules, so a refused request never pays for them. It sits on the schema, so it covers POST, GET, and WebSocket. With the variable on, a backend is open to both requests again, so only local and CI set it.

**Request limits.** `OverlappingFieldsCanBeMergedRule` compares every pair of fields that share a name, again at every level of `... { }`. One anonymous request of 2.4 KB blocked the event loop for 30 seconds that way. The cost of a request is a product of several factors, so each factor has its own limit, whatever `GRAPHQL_INTROSPECTION` is:

| Limit | Value | The cost it bounds |
| --- | --- | --- |
| Body of a POST | 65,536 bytes, else HTTP 413 | Reading JSON and scanning the text |
| WebSocket message | 65,536 bytes, else the connection closes | The same, over WebSocket |
| Tokens of a query | 1,000 | Parsing |
| Parts of a query | 100 together | Nesting, spreads, arguments, and values |
| Comparisons of two fields | 5,000 | The rule that compares fields |
| Printing of an argument value | Once per value | The same rule prints both values at each comparison |
| Lookup of a selection set | By identity | The same rule hashes the whole selection set at each comparison |
| Locations in errors | None | An error computed a line and a column for each field it names |
| Error message in the reply | 1,000 characters | A conflict names every pair of fields, so a 64 KB request got a 39 MB reply |
| Validation message in memory | 1,000 characters | The full messages of one request kept 34 MB until the garbage collector ran |
| Error message in the log | 300 characters | The log printed the query again for each field |
| Traceback of a `RecursionError` outside a resolver | None | A 512-byte query nested too deep wrote 150 KB to the log |

A part is a field, a fragment spread, an inline fragment, an argument, a list or object literal, or an item in one. A part inside a fragment counts once, however often the request spreads that fragment. The schema extension `RequestLimitFirst` sets the token limit and runs `RequestLimit`, which counts the parts, alone before every other rule. Both refuse with `BAD_REQUEST`.

`RequestLimitFirst` also puts `FieldsCanBeMerged` in place of `OverlappingFieldsCanBeMergedRule`. Without locations, graphql-core takes two selection sets with the same text for one, and checks the second with the types of the first. `FieldsCanBeMerged` looks each set up by identity, which keeps them apart. The rule `ShortMessages`, which it also adds, reports nothing itself. It cuts the message of every other rule before graphql-core stores it.

A request with `GRAPHQL_INTROSPECTION` off stays under 0.25 seconds on the development machine at these limits. A new rule, a new kind of argument, or an upgrade of graphql-core or Strawberry can add a cost that no limit bounds, so measure again after each. The comparison limit and the single printing replace two globals of graphql-core, `MAX_FIELD_COMPARISONS` and `stringify_value`, and an upgrade can rename either. `apps/backend/tests/test_graphql_request_cost.py` then fails.

Source: `apps/backend/app/graphql/schema.py`, `apps/backend/app/main.py`, and the start commands in `apps/backend/Dockerfile` and `docker-compose.yml`.

Three extensions of strawberry-graphql 0.339.1 look like the fix and are unsafe with graphql-core 3.3.1:

| Extension | Why it does not help |
| --- | --- |
| `DisableIntrospection` | Adds the refusal and keeps the slow rule, so validation still blocks |
| `MaxAliasesLimiter` | Walks a fragment again at each spread, so its own cost doubles at each level |
| `QueryDepthLimiter` | Walks fragments the same way, also in a query without introspection |

### Composition

#### 12. Composition root and manual dependency injection · Clean Architecture's Main, Mark Seemann's *Composition Root* · now for the import, restructuring for the API

**Problem.** Code that builds its own engine, HTTP client, or provider cannot be given a fake, and wiring spread across modules hides what the app depends on.

**Shape.** `bootstrap.py` turns `Settings` into a frozen `Dependencies` object. The restructuring starts it with `new_uow` only, and each milestone adds the field it needs. `main.py` calls it once and puts it in the GraphQL context; `importer.py` calls it for the CLI. Nothing else constructs an adapter. There is no DI container.

```python
@dataclass(frozen=True)
class Dependencies:
    new_uow: Callable[[], UnitOfWork]
    provider: ChatProvider | None
    verifier: TokenVerifier
    clock: Clock


def build(settings: Settings) -> Dependencies: ...
```

Adapters take their own dependencies as arguments with real defaults, so tests can pass fakes:

```python
class NominatimGeocoder:
    def __init__(
        self,
        user_agent: str = DEFAULT_USER_AGENT,
        *,
        fetch: Fetch = fetch_url,
        clock: Callable[[], float] = time.monotonic,
        sleep: Callable[[float], None] = time.sleep,
    ) -> None: ...
```

Source today: `apps/backend/app/geocoding.py`, `apps/backend/app/importer.py`.

#### 13. Settings read once · M4

**Problem.** `os.environ` is read in `db.py`, `main.py`, and `importer.py`. With four OpenAI variables added, a missing one would surface deep inside a request.

**Shape.** `settings.py` holds a frozen `Settings` and `Settings.from_env()`, using plain `os.environ` and no new dependency. Only the composition roots call it. `openai_ready` is true only when the key, the model, and both prices are present; otherwise `Dependencies.provider` is `None` and every turn falls back.

### AI safety

#### 14. Capability-limited tool and allow-listed output · M4

**Problem.** The user can talk the LLM into things. If a tool argument can turn off "vegetarian", a sentence in the chat can turn it off. If the final answer is trusted, the LLM can invent a dish.

**Shape.**
- **Arguments only narrow.** `SearchToolArgs` in `application/search_tool.py` is a Pydantic model with `extra="forbid"`. `vegetarian_only` and `extra_avoided_foods` add to the profile; no field removes a constraint. The tool reads the profile through the unit of work; the LLM never passes it.
- **Relaxation is a flag.** `relax_radius` and `relax_budget` are booleans with fixed factors, ×2 radius and +30% budget, once.
- **Parse, then allow-list.** The final answer is parsed into `FinalAnswerModel` (`reply`, at most three `dish_ids`). Each ID is kept only if `ChatRepository.returned_ids` has it for this session.
- **Bounded loop.** At most three tool calls and 20 seconds per turn, timed with `Clock.monotonic`. Going past either ends in fallback.

Source: `wiki/decisions/2026-12-18-recommend-through-an-agent.md`.

#### 15. One fallback path and a fail-closed budget guard · M4

**Problem.** The provider can fail, time out, return junk, or be over budget. Each failure handled on its own grows into many half-tested branches.

**Shape.** Every failure calls `fallback_reply(uow, context, reason)`, which runs the same search with the profile, the location, and the current time and takes the top three. `reason` is a closed enum in `domain/chat.py`: `provider_error`, `timeout`, `invalid_output`, `no_valid_ids`, `monthly_budget`, `daily_turns`, `not_configured`. It is stored in `agent_turns.fallback_reason`.

The budget guard in `domain/spending.py` runs before the first provider call. When OpenAI is not configured, the guard answers `not_configured`, so the app never spends money it cannot count.

### Data

#### 16. Forward-only migrations · now

Every schema change is a hand-written Alembic revision with a numbered ID. No down-migrations; production recovers with a new forward migration or a Supabase backup. Source: `apps/backend/alembic/versions/`, `wiki/CONVENTIONS.md`.

## 7. Patterns deliberately not used

| Pattern | Why not here |
| --- | --- |
| ORM entities with relationships | Lazy loading hides queries. Core tables with explicit `select` keep every query in the adapter |
| Generic `BaseRepository[T]` | Each table has different queries. A base class adds indirection and shares no code |
| DI container | Two composition roots and a handful of dependencies. Arguments are enough |
| Message bus and domain events, cosmicpython part 2 | No use case triggers another. The agent loop is one synchronous request |
| Aggregates with version numbers for concurrency | One user edits one profile and one chat at a time. The web app sends one message at a time |
| CQRS with separate read models | Reads and writes share small tables. Cards are read by ID in one query |
| DataLoader | No N+1 to batch, because cards are loaded by an ID list |
| Background worker or queue | A reply is bounded at 20 seconds within the request. Redis waits for a measured need, per the playbook |
| Async SQLAlchemy | One worker thread per slow resolver is simpler at this load |
| Microservices | The playbook sets a modular monolith |

## 8. Testing by layer

| Layer | Test | Doubles | Database | Folder |
| --- | --- | --- | --- | --- |
| Domain | Unit, many small cases | None needed | No | `tests/unit/domain/` |
| Application | Unit, one test per rule of a use case | `FakeUnitOfWork`, `ScriptedProvider`, `FakeClock`, a fake geocoder | No | `tests/unit/application/` |
| Postgres adapters | Integration, against the Compose Postgres | | Yes | `tests/integration/adapters/` |
| Other adapters | Unit, with a fake transport | Fake `fetch`, fake HTTP client | No | `tests/unit/adapters/` |
| Entry points | Integration through `TestClient`, with a test JWT key | `ScriptedProvider` | Yes | `tests/integration/entrypoints/` |
| Dependency rule | `ast` scan of imports | | No | `tests/test_architecture.py` |
| Agent quality | The eval in `docs/eval-scenarios.md` | Real OpenAI | Yes | By hand |

**Contract tests keep fakes honest.** Each repository's tests run twice through a parametrized fixture: once against the in-memory fake, once against Postgres. A fake that drifts from the real adapter fails the same test.

Safety tests (`docs/PRD.md`, Evaluation) live at the application level: `ScriptedProvider` sends hostile tool arguments, invented IDs, and broken JSON, and the test checks the reply, not the prompt.

## 9. Restructuring from the current layout

One pull request, R1 in `docs/roadmap.md`, before M2, with no change in behaviour: files move and rename, every test passes before and after, and the commands stay the same because `app.main:app` and `python -m app.importer` keep their names.

| Today | Target |
| --- | --- |
| `app/catalog.py` | `app/domain/catalog.py`, plus `WriteCounts` from the catalog repository |
| `app/areas.py` | `app/domain/areas.py` |
| `app/services/catalog_rows.py` | `app/adapters/excel/catalog_sheet.py` |
| `app/services/catalog_import.py` | `read_workbook` to `app/adapters/excel/catalog_sheet.py`, `resolve_coordinates` to `app/application/catalog_import.py` |
| `app/services/app_info.py` | `app/application/app_info.py` |
| `app/geocoding.py` | `Geocoder` to `app/application/ports.py`, `NominatimGeocoder` to `app/adapters/nominatim.py` |
| `app/repositories/catalog.py` | Tables to `app/adapters/postgres/tables.py`, queries to `app/adapters/postgres/catalog.py` |
| `app/repositories/app_meta.py` | `app/adapters/postgres/app_meta.py`, a class on the unit of work's connection instead of opening its own session |
| `app/repositories/database.py` | `app/adapters/postgres/database.py` |
| `app/services/database_status.py` | `app/application/database_status.py`, with the check behind a port |
| `app/db.py` | `app/adapters/postgres/engine.py` |
| `app/graphql/schema.py` | `app/entrypoints/graphql/schema.py`, `errors.py`, `context.py`, `resolvers/system.py`. `appMeta` calls a use case instead of the repository |
| `app/main.py`, `app/importer.py`, `app/version.py` | Stay, and build their dependencies through `bootstrap.py` |
| `tests/test_*.py` | `tests/unit/...` and `tests/integration/...` by layer |

New in the same pull request, because the moved code needs them to keep the dependency rule:

- `application/ports.py` with `UnitOfWork`, `CatalogRepository`, `AppMetaRepository`, and `Geocoder`
- `application/errors.py` with `StorageUnavailable`
- `adapters/postgres/unit_of_work.py`, and the catalog and app_meta repositories as classes
- `application/catalog_import.py` gains `import_catalog(uow, geocoder, restaurants, progress)`, so `importer.py` stops opening transactions itself
- `bootstrap.py` with `Dependencies(new_uow)`, and a GraphQL context that carries it
- `tests/fakes.py` with `FakeUnitOfWork`, and `tests/test_architecture.py`

`wiki/ARCHITECTURE.md` and `docs/technical-design.md` already name the new paths. The same pull request updates what still points at old files: the `Source:` lines in `wiki/GLOSSARY.md`, `docs/PRD.md`, and the ADRs, and the test paths in `wiki/operations/commands.md` and `wiki/TESTING.md`.

## Related

- [Architecture overview, arc42](README.md)
- [Frontend architecture](frontend.md)
- [Technical design](../technical-design.md)
- [Conventions](../../wiki/CONVENTIONS.md)
