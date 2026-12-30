# Technical design: baozi-food MVP

Created: 2026-12-18 · Status: proposed, waiting for the owner's review

Step 3 of `docs/engineering-playbook.md`. The requirements are in `docs/PRD.md`, the system overview is in `wiki/ARCHITECTURE.md`, the full architecture is in `docs/architecture/`, and the decisions are in `wiki/decisions/`.

Backend paths on this page follow the layers in `docs/architecture/backend.md`: `domain/`, `application/`, `adapters/`, `entrypoints/`. The code moves there in R1 of `docs/roadmap.md`.

## Database

### ERD

```mermaid
erDiagram
    restaurants ||--o{ opening_shifts : "opens in"
    restaurants ||--o{ dishes : serves
    profiles ||--o{ chat_sessions : owns
    chat_sessions ||--o{ chat_messages : holds
    chat_sessions ||--o{ session_dishes : "saw"
    dishes ||--o{ session_dishes : "seen as"
    profiles ||--o{ choices : makes
    dishes ||--o{ choices : "chosen as"
    chat_sessions ||--o{ agent_turns : "spent in"
```

### Tables

`user_id` is the Supabase Auth user ID from the JWT. It has no foreign key, because the local Postgres has no `auth` schema. Every query on an account's rows filters by it.

| Table | Columns | Notes |
| --- | --- | --- |
| `restaurants` | `id` bigint PK, `code` text unique, `name` text, `address` text, `ward` text, `old_district` text null, `lat` double null, `lng` double null, `style` text, `hours_known` bool, `note` text null, `hidden` bool, `updated_at` timestamptz | `code` is `ma_quan`. `hidden` is set when a new import lacks the code |
| `opening_shifts` | `restaurant_id` FK, `opens_min` int, `closes_min` int | Minutes from midnight, 0 to 1440. `closes_min <= opens_min` means the shift passes midnight. "24/24" is 0 to 1440. No row and `hours_known = false` means unknown |
| `dishes` | `id` bigint PK, `restaurant_id` FK, `name` text, `dish_type` text, `vegetarian` bool, `price_min` int null, `price_max` int null, `spice_level` int not null, `hidden` bool | Unique on `restaurant_id, name`. Prices in VND. `spice_level` is from 0 to 3 |
| `profiles` | `user_id` uuid PK, `max_radius_km` numeric default 3, `default_wards` text[], `default_old_districts` text[], at least one of the two not empty, `budget_vnd` int, `preferred_dish_types` text[], `preferred_styles` text[], `avoided_foods` text[], `vegetarian` bool, `updated_at` timestamptz | One row per account |
| `chat_sessions` | `id` uuid PK, `user_id` uuid, `started_at` timestamptz | |
| `chat_messages` | `id` bigint PK, `session_id` FK, `role` text (`user`, `assistant`), `text` text, `dish_ids` bigint[], `mode` text null (`agent`, `fallback`), `created_at` timestamptz | Cards are rebuilt from `dish_ids` when read, so a hidden dish still shows |
| `session_dishes` | `session_id` FK, `dish_id` FK, `suggested` bool | A row per dish the search tool returned in the session. `suggested` is true once it was shown as a card. The agent's IDs are checked against it, "Chọn" requires `suggested`, and "Món khác" excludes `suggested` |
| `choices` | `id` bigint PK, `user_id` uuid, `dish_id` FK, `session_id` FK, `chosen_at` timestamptz | Delete removes the row |
| `agent_turns` | `id` bigint PK, `user_id` uuid, `session_id` FK, `created_at` timestamptz, `mode` text, `fallback_reason` text null, `model` text null, `input_tokens` int, `output_tokens` int, `cost_usd` numeric(10,6), `latency_ms` int | One row per reply. The $5 monthly cap sums `cost_usd`, the 30-per-day limit counts `mode = 'agent'`, the speed criterion reads `latency_ms` |

Ward, old district, dish type, and restaurant style are text validated against lists in `app/domain/areas.py` and `app/domain/catalog.py`, served to the frontend by `profileOptions`. Adding a value is a code change, not a migration.

Days and months for limits and history use Vietnam time, UTC+7 with no daylight saving, computed as a fixed offset so the backend image needs no time zone database.

## GraphQL contract

The existing fields `health`, `appInfo`, `appMeta`, `appVersion`, and the `server*` fields stay. The MVP adds the types below. `databaseReachable` is public: it runs `select 1` and returns `false`, with no entry in `errors`, when the database does not answer within 8 seconds or the check fails. `dish` is public until M3: it returns one dish, hidden or not, by its id.

`databaseCheckFailures` is public: it returns how many `databaseReachable` checks have failed since the backend process started, and that start time as `since`. It opens no database connection. The count lives in the memory of the process, so a restart sets it back to 0. `docs/deploy.md` shows how to read it.

Every request has limits, because one costly request would block all the others:

- A query over 1,000 tokens, or over 100 parts together, is refused with `BAD_REQUEST`. A part is a field, a fragment spread, an inline fragment, an argument, a list or object literal, or an item in one.
- A query whose repeated fields need more than 5,000 comparisons is refused with `BAD_REQUEST`.
- A POST body over 65,536 bytes gets HTTP status 413, and a WebSocket message over that size closes the connection.
- An entry in `errors` has no `locations`, except for a syntax error. A message with the code `BAD_REQUEST` that names a problem in the query is cut at 1,000 characters.

Pattern 11 of `docs/architecture/backend.md` gives the reason for each limit. A new kind of cost needs a new measurement.

```graphql
type Query {
  me: Profile
  profileOptions: ProfileOptions!
  chatSession(id: ID!): ChatSession
  history: [Choice!]!
  databaseReachable: Boolean!
  databaseCheckFailures: DatabaseCheckFailures!
  dish(id: ID!): Dish
}

type DatabaseCheckFailures {
  count: Int!
  since: String!
}

type Dish {
  id: ID!
  name: String!
  spiceLevel: Int!
}

type Mutation {
  saveProfile(input: ProfileInput!): Profile!
  startChatSession: ChatSession!
  sendMessage(input: SendMessageInput!): ChatMessage!
  chooseDish(sessionId: ID!, dishId: ID!): Choice!
  deleteChoice(id: ID!): Boolean!
  deleteAllChoices: Int!
}

type Profile {
  maxRadiusKm: Float!
  defaultWards: [String!]!
  defaultOldDistricts: [String!]!
  budgetVnd: Int!
  preferredDishTypes: [String!]!
  preferredStyles: [String!]!
  avoidedFoods: [String!]!
  vegetarian: Boolean!
}

input ProfileInput {
  maxRadiusKm: Float! = 3
  defaultWards: [String!]! = []
  defaultOldDistricts: [String!]! = []
  budgetVnd: Int!
  preferredDishTypes: [String!]! = []
  preferredStyles: [String!]! = []
  avoidedFoods: [String!]! = []
  vegetarian: Boolean! = false
}

type ProfileOptions {
  wards: [String!]!
  oldDistricts: [String!]!
  dishTypes: [String!]!
  restaurantStyles: [String!]!
}

input LocationInput {
  lat: Float!
  lng: Float!
}

input SendMessageInput {
  sessionId: ID!
  text: String!
  location: LocationInput
}

type ChatSession {
  id: ID!
  startedAt: String!
  messages: [ChatMessage!]!
}

enum ChatRole { USER ASSISTANT }
enum ReplyMode { AGENT FALLBACK }

type ChatMessage {
  id: ID!
  role: ChatRole!
  text: String!
  cards: [DishCard!]!
  mode: ReplyMode
  sentAt: String!
}

type Shift {
  opensAt: String!
  closesAt: String!
}

type DishCard {
  dishId: ID!
  dishName: String!
  dishType: String!
  restaurantName: String!
  address: String!
  ward: String!
  oldDistrict: String
  priceMinVnd: Int
  priceMaxVnd: Int
  hoursKnown: Boolean!
  shifts: [Shift!]!
  distanceKm: Float
  note: String
  mapsUrl: String!
}

type Choice {
  id: ID!
  chosenAt: String!
  card: DishCard!
}
```

Timestamps are ISO 8601 strings, like the existing `serverTime`. `distanceKm` is set only on a card from the current reply with a location; cards read back later have none, because the location is not stored. `mapsUrl` is a Google Maps search URL built from the name and address. `text` in `SendMessageInput` is at most 500 characters.

### Error format

Errors keep the current format: an entry in `errors` with `extensions.code`, and the frontend writes the text from the code.

| Code | When |
| --- | --- |
| `UNAUTHENTICATED` | No token, or the token fails verification. Every new field needs a token, except the public `databaseReachable` and `databaseCheckFailures`, and `dish`, which is public until M3 |
| `PROFILE_REQUIRED` | `startChatSession` or `sendMessage` before `saveProfile` |
| `NOT_FOUND` | A session, choice, or dish that does not exist or belongs to another account. The two cases are not told apart |
| `BAD_REQUEST` | Input that fails validation, including `chooseDish` on a dish not suggested in that session |
| `DATABASE_UNAVAILABLE` | The database cannot be reached |
| `INTERNAL_ERROR` | Anything else. The message is masked |

An AI failure is not an error. `sendMessage` returns a message with `mode: FALLBACK`.

## Search

`domain/search.py` is the only code that decides which dishes may appear, and `application/search_tool.py` is the only code that runs it. The agent tool and the fallback both go through `search_tool`.

The data is small, about 500 dishes, so the catalog repository loads every visible dish with its restaurant and shifts in one query, and the pure rules in `domain/search.py` filter and rank in Python. Revisit this past about 10,000 dishes.

Inputs: the profile, an optional location, the target time, and optional arguments from the agent: dish keywords, dish types, styles, an area (a ward or an old district), a budget, a radius, `vegetarian_only`, extra avoided foods, `relax_radius`, `relax_budget`, `exclude_suggested`.

1. **Hard constraints.** Vegetarian when the profile or the argument says so. Avoided foods from the profile plus the argument. A restaurant with known hours that is closed at the target time. The arguments can only add to these, never remove.
2. **Area.** A restaurant is in the areas when its ward is one of the wards or its old district is one of the old districts. With a location, restaurants with coordinates within the radius, plus restaurants without coordinates in the areas. Without a location, the areas only. An area argument replaces the default areas; a radius argument replaces the profile radius.
3. **Budget.** `price_min` at most the budget, or unknown.
4. **Relaxation.** `relax_radius` doubles the radius in force and `relax_budget` raises the budget in force by 30%, once. The tool reports what it relaxed. There is no larger step.
5. **Agent narrowing.** Dish keywords and dish types match the dish, styles match the restaurant. `exclude_suggested` removes dishes already shown in the session.
6. **Ranking**, in order: not chosen in the last 3 days (by dish or dish type) first, more preference matches first, nearer first with unknown distance last, known hours first, known price first, then dish ID.
7. Return at most 10 candidates, each with its relaxation flags, and record them in `session_dishes`.

Text matching folds case and Vietnamese accents (and đ to d) and matches whole words. For avoided foods this can exclude more than intended, which is the safe direction for a hard constraint.

Distance is the haversine distance in kilometres.

## Agent flow

```mermaid
sequenceDiagram
    participant UI as Frontend
    participant R as Resolver
    participant A as application/agent
    participant S as application/search_tool
    participant P as ChatProvider port
    UI->>R: sendMessage(text, location)
    R->>A: reply(user, session, text, location)
    A->>A: check monthly spend and daily turns
    loop at most 3 tool calls, 20 s in total
        A->>P: messages + search_dishes tool
        P-->>A: tool call
        A->>S: search(profile, location, args)
        S-->>A: candidates
    end
    P-->>A: final {reply, dish_ids}
    A->>A: validate, drop unknown IDs, save turn
    A-->>R: ChatMessage
    R-->>UI: text + cards built from the database
```

1. **Limits.** If this month's `cost_usd` has reached $5, or the account has 30 agent turns today, answer with fallback.
2. **Context.** System prompt with the persona and the "never" rules, the time in Vietnam, a summary of the profile, whether a location was sent, the dishes already suggested in the session, the session's earlier user and assistant texts, and the new message. Old sessions are not included.
3. **Loop.** The provider may call `search_dishes` up to three times. Its arguments map to the search inputs above. The whole turn has a 20 second deadline.
4. **Final answer.** Structured output `{reply: string, dish_ids: int[]}` with at most three IDs, validated with Pydantic.
5. **Validation.** IDs not returned by search in this session are dropped. If the agent gave IDs and none survived, or the output is invalid, or the provider fails or times out, answer with fallback. An empty `dish_ids` is valid: the agent is asking a question or saying nothing fits.
6. **Persist.** The user message, the assistant message, `suggested` on the shown dishes, and the `agent_turns` row.

**Fallback** calls search with the profile, the location, and the current time, takes the top three, and replies "Trợ lý đang nghỉ, đây là 3 món hợp với bạn nhất lúc này."

**Provider boundary.** `app/adapters/openai_provider.py` holds the only OpenAI import. `application/agent` talks to the `ChatProvider` port (send messages and tools, get a tool call or a final answer with token counts), so tests replace it with a scripted fake.

**Model and cost.** `OPENAI_MODEL` names the model. `OPENAI_INPUT_USD_PER_MTOK` and `OPENAI_OUTPUT_USD_PER_MTOK` give its prices, and each turn's cost is computed from the token counts. When any of the three is missing, the backend answers every turn with fallback rather than spend untracked money. The model is chosen by running the quality eval on candidate models and taking the cheapest one that meets 80% and 10 seconds at p95.

## Import

`uv run python -m app.importer <file.xlsx>` with `DATABASE_URL` pointing at the target database.

1. Read with `openpyxl` and validate every row against the template in `docs/PRD.md`. Any invalid row: print all of them and stop.
2. Geocode each restaurant that has coordinates neither in the file nor in the database, which includes one whose earlier geocoding failed, through Nominatim, one request per second, with a User-Agent naming the app. Uses the standard library HTTP client, so no new dependency. `--no-geocode` skips this step. See `wiki/decisions/2026-12-18-geocode-with-nominatim.md`.
3. In one transaction: upsert restaurants by `code`, replace their shifts, upsert dishes by restaurant and name, and set `hidden` on restaurants and dishes missing from the file.
4. Print counts: added, updated, hidden, geocoded, not geocoded.

## Frontend

| Route | Purpose |
| --- | --- |
| `/login`, `/signup` | Supabase Auth with email and password |
| `/onboarding` | Profile form, shown until a profile exists |
| `/` | Chat with Baozi, dish cards, "Chọn", "Chat mới". `?session=<id>` names the current session, so a reload keeps it |
| `/profile` | Edit the profile |
| `/history` | Choices, delete one or all |
| `/dishes/[id]` | One dish's name and its spice level in words. Once the dish is shown, the browser tab is titled with the dish's name, then "baozi-food". A failed load can be tried again on the page |

Forms use React Hook Form and Zod. The GraphQL client adds the Supabase access token as `Authorization: Bearer`, so the backend CORS allow list adds the `authorization` header. Location comes from the browser on each message and is never stored.

## Configuration

| Variable | Where | Purpose |
| --- | --- | --- |
| `DATABASE_URL` | Backend | Postgres. Supabase in production |
| `FRONTEND_ORIGIN` | Backend | CORS origin |
| `GRAPHQL_INTROSPECTION` | Backend, local and CI only | `on` lets a client read the schema, which codegen needs. Any other value, or none, refuses it |
| `SUPABASE_URL` | Backend | Where the backend fetches the JWT signing keys |
| `OPENAI_API_KEY`, `OPENAI_MODEL`, `OPENAI_INPUT_USD_PER_MTOK`, `OPENAI_OUTPUT_USD_PER_MTOK` | Backend | Agent provider and cost |
| `NEXT_PUBLIC_API_URL` | Frontend | GraphQL endpoint |
| `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Frontend | Supabase Auth in the browser. The publishable key is public by design |

## New dependencies in Step 5

Each is already in the playbook's stack.

| Package | Side | Reason |
| --- | --- | --- |
| `openai` | Backend | Agent provider |
| `openpyxl` | Backend | Import |
| `pyjwt[crypto]` | Backend | Verify Supabase JWTs |
| `@supabase/supabase-js` | Frontend | Login |
| `react-hook-form`, `zod`, `@hookform/resolvers` | Frontend | Forms |
| `@graphql-codegen/client-preset` | Frontend, dev | Typed documents, so the gateway checks variables and results. Approved by the owner on 2026-12-18, added before Step 5 |

## Tests

| What | Level | Where it runs |
| --- | --- | --- |
| Search: every constraint, cap, ranking key, overnight shift | Unit, with the invented fixture | CI |
| Agent loop: scripted fake provider returning invented IDs, attempts to drop vegetarian, broken JSON, timeouts, limits | Unit | CI |
| Resolvers: auth, ownership, error codes | Integration with Postgres | CI |
| Import: validation, hidden rows, coordinate reuse, geocoder faked | Integration | CI |
| Frontend: forms, cards, fallback text, ingredient warning line | Component | CI |
| `docs/eval-scenarios.md` against real OpenAI | Quality eval | By hand |

## Risks

- **Cold starts.** Render's free plan stops an idle service, and the first request after that waits for it to start, which breaks the 10 second target. Either a paid instance or measuring p95 on warm requests only. The owner decides before M8 in `docs/roadmap.md`.
- **Geocoding accuracy.** Nominatim is weak on Vietnamese alley addresses, so some coordinates will be off. The `lat` and `lng` columns let the owner fix them.
- **Supabase free projects** may pause after a long idle period.
