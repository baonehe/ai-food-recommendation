# Frontend architecture

Created: 2026-12-18 · Status: accepted by the owner on 2026-12-18

C4 level 3 for the **web app** container in `apps/frontend/`. It is section 5, level 2, of the arc42 description in [README.md](README.md). The routes and the GraphQL contract are in `docs/technical-design.md`. The design tokens and the look of components are decided in M5 and are not covered here.

The decision behind this page is `wiki/decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md`.

**References.**

| Source | What this page takes from it |
| --- | --- |
| Feature-Sliced Design 2.1, feature-sliced.design | Layers, slices, segments, public APIs, the import rule, "pages first" |
| FSD's guide "Usage with Next.js" | Route files outside `src/`, the `_app` and `_pages` layer names |
| TanStack Query documentation | Server state, query keys, optimistic updates through the UI |
| Next.js App Router documentation | Route groups, layouts, client components |

**Status labels.** Paths on this page are the target layout. **now** means it already works in the code, under the current paths listed in [section 10](#10-restructuring-from-the-current-layout). **restructuring** means the restructuring pull request in section 10 brings it in. **M5** and **M6** come from `docs/roadmap.md`.

## 1. Style

Feature-Sliced Design splits the code three ways.

**Layers**, from top to bottom. A module imports only from layers below its own.

| Layer | Holds | In baozi-food |
| --- | --- | --- |
| `_app` | What the whole app needs once: providers, guards, global styles. No slices | QueryClient and its policy, the auth listener, `AuthGate`, `ProfileGate` |
| `_pages` | One slice per screen | `login`, `signup`, `onboarding`, `chat`, `profile`, `history`, `dish`, and `home` until M6 |
| `widgets` | Large blocks reused by several pages | `app-header`, `database-status` |
| `features` | A user action reused by several pages | `edit-profile`, used by onboarding and profile |
| `entities` | A business thing reused by several pages or features | `viewer`, `profile`, `dish`, `choice` |
| `shared` | Code with no business meaning. No slices | The API gateway, generated GraphQL types, shadcn/ui, small utilities, config |

FSD names the top two layers `app` and `pages`. Next.js gives those folder names a meaning of its own, so FSD's Next.js guide renames them `_app` and `_pages`.

**Slices** split a layer by business area: `entities/dish`, `_pages/chat`.

**Segments** split a slice by purpose:

| Segment | Holds |
| --- | --- |
| `ui` | Components |
| `api` | `.graphql` documents, query and mutation hooks, query keys |
| `model` | Types, Zod schemas, state, pure mapping functions |
| `lib` | Helpers used inside the slice |
| `config` | Constants |

Four rules:

1. **Downward only.** A layer imports only from the layers below it.
2. **No sideways imports.** Two slices on the same layer never import each other. An entity that needs another entity's type uses FSD's `@x` notation: `entities/dish/@x/choice.ts` exports what `entities/choice` may see.
3. **Public API.** Each slice has one `index.ts`, and code outside the slice imports only from it, never from a deeper path.
4. **Pages first.** New code starts in the page that uses it. It moves down to a widget, feature, or entity only when a second page needs it. That is why the chat's message list and composer stay in `_pages/chat`, while `DishCard`, used by chat and history, is an entity.

### Next.js integration

Route files live in `apps/frontend/app/`, outside `src/`, and contain no logic. A page route re-exports a page slice:

```tsx
export { ChatPage as default } from "@/_pages/chat";
```

A layout route composes guards from `_app` and the header from `widgets`. Everything else lives in `src/`, and `@/` points at `src/`.

```mermaid
flowchart TB
    R["Next.js routes<br/>app/"] --> A["_app"]
    R --> P["_pages"]
    R --> W["widgets"]
    A --> E
    A --> S
    P --> W
    P --> F["features"]
    P --> E
    W --> E["entities"]
    F --> E
    E --> S["shared"]
    P --> S
    F --> S
    W --> S
```

## 2. Folder structure

```
apps/frontend/
  app/                                Next.js routes only                                    restructuring
    layout.tsx                        html and body, AppProviders from @/_app                 now as src/app/layout.tsx
    page.tsx                          The skeleton, re-exports @/_pages/home until M6          now as src/app/page.tsx
    dishes/[id]/page.tsx              re-exports @/_pages/dish                                 now as src/app/dishes/[id]/page.tsx
    (auth)/login/page.tsx             re-exports @/_pages/login                                M6
    (auth)/signup/page.tsx            re-exports @/_pages/signup                               M6
    (app)/layout.tsx                  AuthGate                                                 M6
    (app)/onboarding/page.tsx         re-exports @/_pages/onboarding                           M6
    (app)/(main)/layout.tsx           ProfileGate, AppHeader                                   M6
    (app)/(main)/page.tsx             re-exports @/_pages/chat                                 M6
    (app)/(main)/profile/page.tsx     re-exports @/_pages/profile                              M6
    (app)/(main)/history/page.tsx     re-exports @/_pages/history                              M6
  src/
    _app/
      providers/                      AppProviders: QueryClient, auth listener                 now as src/app/providers.tsx
      guards/                         AuthGate, ProfileGate                                    M6
      styles/                         Global CSS                                               M5
    _pages/
      home/                           The walking skeleton                                     now as src/app/page.tsx
      dish/                           One dish's name and spice level                          now as src/app/dishes/[id]/page.tsx
      login/, signup/                 Forms that call Supabase Auth                            M6
      onboarding/, profile/           Use features/edit-profile                                M6
      chat/                           ui: ChatPage, MessageList, Composer, ChooseButton        M6
                                      api: chat.graphql, useChatSession, useStartSession,
                                           useSendMessage, useChooseDish, chatKeys
                                      model: ChatItem, toChatItems
      history/                        ui: HistoryPage, HistoryList; api: useDeleteChoice       M6
    widgets/
      app-header/                     Navigation and sign-out                                  M6
      database-status/                Footer status line on every page                         now as src/app/database-status-footer.tsx
    features/
      edit-profile/                   ui: ProfileForm                                          M6
                                      model: profileSchema, toProfileInput
                                      api: save-profile.graphql, useSaveProfile
    entities/
      viewer/                         model: useSession                                        M6
      profile/                        api: profile.graphql, useMe, useProfileOptions, keys     M6
      dish/                           ui: DishCard; lib: formatPrice, formatShifts             M6
      choice/                         api: history.graphql, useHistory, choiceKeys             M6
    shared/
      api/                            request, ApiError, unwrap, error messages, supabase      now as src/lib/graphql-client.ts and src/lib/error-messages.ts
      api/gql/                        Generated by codegen, never edited                       now as src/gql/
      ui/                             shadcn/ui primitives, one folder each                    M5
      lib/                            cn, getLocation                                          M5, M6
      config/                         NEXT_PUBLIC_* values, read in one place                  M6
```

## 3. Import rules

| From | May import | Must not import |
| --- | --- | --- |
| `app/` routes | Public APIs of `_app`, `_pages`, `widgets` | `features`, `entities`, `shared` |
| `_app` | `widgets`, `features`, `entities`, `shared` | `_pages` |
| `_pages/<slice>` | `widgets`, `features`, `entities`, `shared` | Another page |
| `widgets/<slice>` | `features`, `entities`, `shared` | `_pages`, another widget |
| `features/<slice>` | `entities`, `shared` | Higher layers, another feature |
| `entities/<slice>` | `shared`, and another entity only through `@x` | Higher layers |
| `shared` | Itself and third-party packages | Any other layer |

Everywhere: import a slice through its `index.ts` only. `@/entities/dish` is allowed, `@/entities/dish/ui/DishCard` is not.

**Enforcement.** ESLint's built-in `no-restricted-imports`, with one `files` block per layer that forbids the layers above and deep paths. It needs no new dependency. Steiger, FSD's own linter, also checks public APIs and slices used by one page only. It is the upgrade if the ESLint rules grow hard to read, and it is a new dev dependency.

## 4. Components

C4 level 3, for the web app container. Each box is a slice.

```mermaid
flowchart TB
    diner["Diner<br/>[Person]"]
    subgraph web["Web app [Container: Next.js]"]
        routes["Routes<br/>[Component: app/]"]
        appl["_app<br/>[Component]<br/>providers, guards"]
        pchat["_pages/chat<br/>[Component]"]
        ppro["_pages/profile, onboarding<br/>[Component]"]
        phis["_pages/history<br/>[Component]"]
        pauth["_pages/login, signup<br/>[Component]"]
        header["widgets/app-header<br/>[Component]"]
        editp["features/edit-profile<br/>[Component]"]
        viewer["entities/viewer<br/>[Component]"]
        profile["entities/profile<br/>[Component]"]
        dish["entities/dish<br/>[Component]"]
        choice["entities/choice<br/>[Component]"]
        sapi["shared/api<br/>[Component]<br/>gateway, Supabase client"]
        slib["shared/lib<br/>[Component]<br/>getLocation"]
    end
    api["API<br/>[Container]"]
    auth["Supabase Auth<br/>[external]"]

    diner --> routes
    routes --> appl
    routes --> pchat
    routes --> ppro
    routes --> phis
    routes --> pauth
    routes --> header
    appl --> viewer
    appl --> profile
    pchat --> dish
    pchat --> choice
    pchat --> slib
    ppro --> editp
    editp --> profile
    phis --> choice
    phis --> dish
    pauth --> sapi
    header --> viewer
    viewer --> sapi
    profile --> sapi
    choice --> sapi
    pchat --> sapi
    sapi -- "GraphQL, Bearer JWT" --> api
    sapi -- "sign-up, login, session" --> auth
```

## 5. Runtime: sending a message through the slices

```mermaid
sequenceDiagram
    participant U as Diner
    participant C as _pages/chat ui
    participant G as shared/lib getLocation
    participant H as _pages/chat api useSendMessage
    participant S as shared/api request
    participant Q as QueryClient cache
    participant API as API container
    U->>C: types, presses send
    C->>G: getLocation()
    G-->>C: lat, lng or null
    C->>H: mutate({sessionId, text, location})
    H-->>C: isPending, variables
    C->>C: shows the user's bubble from variables
    H->>S: request(SendMessageDocument, input, {timeoutMs: 30000})
    S->>S: Bearer token, timeout
    S->>API: POST /graphql
    API-->>S: ChatMessage or errors[].extensions.code
    S-->>H: {data} or {code}
    H->>Q: append both messages to chatKeys.session(id)
    Q-->>C: re-render with DishCard from entities/dish
```

## 6. Server and client components

Supabase JS keeps the session in `localStorage`, which the server cannot read, and every API request needs that token. So:

- Screens that show account data are client components and fetch in the browser through TanStack Query.
- Server components are used for what needs no account: the root layout, metadata, and route files that only re-export.
- Guards run in the browser (pattern 10). They are a convenience. The API checks the token on every field.

Rendering account data on the server would need the session in cookies through `@supabase/ssr`, a new dependency and a change to the auth design, so it needs an ADR.

## 7. Design patterns

Grouped by concern. Each says where it lives, whether it works now, the problem it solves, and its shape.

### Structure

#### 1. Thin routes, pages first · FSD 2.1 · restructuring

**Problem.** When route files hold fetching, forms, and markup, a component used on two screens gets copied, and a screen cannot be tested without the router. When everything is split into features and entities up front, a small app drowns in folders that each have one user.

**Shape.** Route files only re-export a page or compose a layout. A page slice holds everything only it uses. Code moves down a layer the day a second page needs it, and not before. When a page slice grows hard to read, it is split into segments, not into new slices.

#### 2. Public API per slice · FSD · restructuring

**Problem.** Deep imports such as `@/entities/dish/ui/DishCard` tie every caller to the inside of a slice, so moving a file breaks code in other slices.

**Shape.** Each slice's `index.ts` exports what others may use, and nothing else.

```ts
export { DishCard } from "./ui/DishCard";
export { formatPrice, formatShifts } from "./lib/format";
export type { DishCardData } from "./model/types";
```

`shared` has no slices, so each of its parts has its own `index.ts`: `shared/api`, `shared/lib`, and one per component in `shared/ui`, such as `shared/ui/button`. Importing a button then does not load every component.

### Data

#### 3. Server state in TanStack Query, UI state in components · now

**Problem.** Copying API data into a global store means writing cache, loading, refetch, and invalidation by hand, and the two copies drift.

**Shape.** Each kind of state has one home. There is no Redux, Zustand, or React context for API data.

| Kind | Example | Home |
| --- | --- | --- |
| Server state | profile, chat session, history | TanStack Query cache |
| Form state | the profile form while editing | React Hook Form |
| UI state | composer text, a card just chosen | `useState` in the component |
| Auth session | the Supabase session | Supabase client, read through `entities/viewer` |
| Current chat | the session ID | The URL (pattern 13) |

Source today: `apps/frontend/src/app/providers.tsx`.

#### 4. One API gateway with typed documents · now · `shared/api`

**Problem.** `fetch` calls spread through components each handle the URL, headers, timeout, and error shape differently, and a query string can drift from the schema.

**Shape.** `request` is the only code that calls the API. It never throws: it returns `{ data }` or `{ code }`, and a network failure, a timeout, or a missing URL each becomes a code. Each operation is written once, in a `.graphql` file in the slice's `api` segment. GraphQL Code Generator's client preset, with `documentMode: "string"`, turns it into a `TypedDocumentString<Result, Variables>`, so one call checks both the variables and the result.

```ts
export async function request<TResult, TVariables>(
  document: TypedDocumentString<TResult, TVariables>,
  variables: TVariables,
  { timeoutMs = DEFAULT_TIMEOUT_MS }: RequestOptions = {},
): Promise<QueryResult<TResult>> { ... }
```

- From M6 `request` reads the access token from the Supabase client in `shared/api` and sends `Authorization: Bearer <token>`. No other code sets headers.
- The default timeout is 10 seconds. The agent's turn deadline is 20 seconds, so `sendMessage` passes 30 seconds; otherwise the browser would give up while the API still saves the reply.
- After editing a `.graphql` file, `npm run codegen` regenerates `shared/api/gql/` with the backend running, and the "Codegen drift" step in CI fails when the committed files are stale.

Source today: `apps/frontend/src/lib/graphql-client.ts`, `apps/frontend/codegen.ts`.

#### 5. Typed error in hooks, one policy for retries and sign-out · M6 · `shared/api`, `_app/providers`

**Problem.** The gateway's `{ code }` is right for the transport, but TanStack Query sees it as success: it does not retry, and a failed refetch replaces good data with the error. Each page would also handle `UNAUTHENTICATED` on its own.

**Shape.** Hooks pass the gateway's result through `unwrap`, which throws an `ApiError` for `{ code }`, so TanStack Query's error state, retries, and "keep the last good data" work.

```ts
export class ApiError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}

export async function unwrap<T>(pending: Promise<QueryResult<T>>): Promise<T> {
  const result = await pending;
  if ("code" in result) {
    throw new ApiError(result.code);
  }
  return result.data;
}
```

The `QueryClient` in `_app/providers` holds the policy for the whole app:

| Rule | Where | Why |
| --- | --- | --- |
| Retry a query at most twice, only for `NETWORK_ERROR` and `DATABASE_UNAVAILABLE` | `defaultOptions.queries.retry` | Other codes will not fix themselves |
| Never retry a mutation | TanStack's default, kept | A retried `sendMessage` would cost a second agent turn |
| `UNAUTHENTICATED` from anything signs out | `QueryCache` and `MutationCache` `onError` | One place, so no page forgets it |
| Signing out clears the cache | The auth listener | The next account on the same browser must not see the last one's data |

The skeleton page keeps the result-object style, and its tests cover it, until M6 replaces it. The dish page keeps the result-object style too, until M6 brings `unwrap`.

The database status footer keeps the result-object style too. With `unwrap`, a failed refetch would keep the last good answer on screen and hide an outage.

#### 6. Error code to text in one table · now, Vietnamese in M6 · `shared/api`

**Problem.** The API never sends text meant for the user. If each component writes its own message, the same code reads differently on two screens.

**Shape.** One `Map` from each code in `docs/technical-design.md` to Vietnamese text, with a fallback for unknown codes. Components show `messageFor(error.code)` and nothing else from the error. A `Map` and not an object literal, so a code such as `constructor` cannot match a built-in property; a test covers that case.

Source today: `apps/frontend/src/lib/error-messages.ts`. Its texts are English until M6.

#### 7. Query hooks and key factories per slice · M6

**Problem.** A query key typed by hand in two places becomes two caches, and an invalidation that misses one leaves stale data.

**Shape.** The slice that owns the data owns its hooks and its keys, in its `api` segment, and exports the keys through its public API.

```ts
export const choiceKeys = {
  all: ["choice"] as const,
  history: () => [...choiceKeys.all, "history"] as const,
};
```

What each mutation does to the cache:

| Mutation | Slice | Cache update |
| --- | --- | --- |
| `saveProfile` | `features/edit-profile` | `setQueryData(profileKeys.me(), result)` |
| `startChatSession` | `_pages/chat` | Runs on the first send when the URL has no session (pattern 13). `setQueryData(chatKeys.session(id), result)` |
| `sendMessage` | `_pages/chat` | Append the user's message and the reply to `chatKeys.session(id)`. Never refetch, because `distanceKm` exists only on the fresh reply |
| `chooseDish` | `_pages/chat` | Invalidate `choiceKeys.all`, imported from `entities/choice` |
| `deleteChoice`, `deleteAllChoices` | `_pages/history` | Remove the rows from `choiceKeys.history()` |

The chat session query uses `staleTime: Infinity`: only this browser changes a session, and a refetch on window focus would drop the distances.

### UI

#### 8. Hooks for data, views for markup · now in part, M6

**Problem.** A component that both fetches and renders can only be tested with a fake network, and states such as loading, empty, and error are easy to forget.

**Shape.** A page's top component calls the hooks and maps their result to one view state. Components in `entities/*/ui` and the page's inner components receive plain props and know nothing about GraphQL or TanStack Query, so their tests pass props without a `QueryClient`.

```tsx
export function HistoryPage() {
  const history = useHistory();
  const remove = useDeleteChoice();
  return <HistoryList state={toHistoryState(history)} onDelete={(id) => remove.mutate(id)} />;
}
```

Source today: `toState` in `apps/frontend/src/app/page.tsx` maps the query result before rendering.

#### 9. Discriminated unions for view state · now

**Problem.** Separate `isLoading`, `error`, and `data` flags allow impossible mixes, and the compiler cannot tell which fields exist.

**Shape.** One `status` or `kind` field decides which other fields exist, and TypeScript narrows on it.

```ts
type ChatItem =
  | { kind: "user"; id: string; text: string; pending: boolean }
  | { kind: "assistant"; id: string; text: string; cards: DishCardData[]; mode: ReplyMode | null }
  | { kind: "failed"; text: string; code: string };
```

A `FALLBACK` reply shows its fixed text and cards like any other reply. `mode` lets a test and a future label tell them apart.

Source today: the `State` type in `apps/frontend/src/app/page.tsx`.

#### 10. Route guards in layouts · M6 · `_app/guards`

**Problem.** Every page checking "logged in?" and "profile saved?" repeats the check, and a new page can forget it.

**Shape.** Nested route groups put each check in one layout.

| Layout | Guard | Otherwise |
| --- | --- | --- |
| `app/(app)/layout.tsx` | `AuthGate`: a Supabase session exists | Redirect to `/login` |
| `app/(app)/(main)/layout.tsx` | `ProfileGate`: `me` is not null | Redirect to `/onboarding` |

`/onboarding` sits inside `(app)` and outside `(main)`, so it needs a login and not a profile. While a check is pending the guard shows the loading state, never the page. The API still enforces both rules with `UNAUTHENTICATED` and `PROFILE_REQUIRED`.

#### 11. Schema-first forms · M6 · `features/edit-profile`

**Problem.** Validation written in the form, the submit handler, and the type separately drifts apart.

**Shape.** One Zod schema per form in the slice's `model` segment. The form's type is `z.infer` of it, React Hook Form validates with `zodResolver`, and one function maps the values to the GraphQL input.

```ts
export const profileSchema = z
  .object({
    maxRadiusKm: z.number().positive(),
    defaultWards: z.array(z.string()),
    defaultOldDistricts: z.array(z.string()),
    budgetVnd: z.number().int().positive(),
    preferredDishTypes: z.array(z.string()),
    preferredStyles: z.array(z.string()),
    avoidedFoods: z.array(z.string().trim().min(1)),
    vegetarian: z.boolean(),
  })
  .refine((v) => v.defaultWards.length + v.defaultOldDistricts.length > 0, {
    path: ["defaultWards"],
  });

export type ProfileValues = z.infer<typeof profileSchema>;
```

The choices for wards, old districts, dish types, and styles come from `useProfileOptions` in `entities/profile`, never from a list in the frontend. Browser validation is for fast feedback; the API validates again. The chat composer applies the same pattern to its one rule, at most 500 characters.

#### 12. Optimistic message, one send at a time · M6 · `_pages/chat`

**Problem.** A reply can take up to 10 seconds. If the user's message appears only with the reply, the app looks frozen. If two sends run at once, replies can arrive out of order.

**Shape.** While `sendMessage` is pending, the page shows the user's bubble from the mutation's `variables` and a typing indicator. This is TanStack Query's "optimistic update through the UI": the cache is untouched until the reply arrives, so nothing needs rolling back. The composer is disabled while a send is pending.

On error the bubble becomes a `failed` item with the text from pattern 6 and a button that sends the same text again. After a `NETWORK_ERROR` the API may still have saved the turn, so the page refetches the session once before offering that button; cards from the refetch have no distance, which is the accepted cost.

#### 13. The URL names the current chat · M6 · `_pages/chat`

**Problem.** The chat must survive a reload, as the owner decided on 2026-12-18. React state loses the session ID on reload. `localStorage` keeps it, but also keeps it after another account signs in on the same browser.

**Shape.** The session ID lives in the URL, `/?session=<id>`, and nowhere else in the browser.

| Situation | What happens |
| --- | --- |
| `/` with no `session` | An empty chat. No session exists yet |
| First send on `/` | `startChatSession`, then `router.replace("/?session=<id>")`, then `sendMessage` |
| Reload, or back to `/?session=<id>` | `chatSession(id)` loads the messages and rebuilds the cards, without distances |
| "Chat mới" | A link to `/` |
| An ID that does not exist or belongs to another account | `NOT_FOUND`. The page replaces the URL with `/` and shows an empty chat |

The session is created on the first send, so opening the page leaves no empty session. `replace`, not `push`, so the back button skips the empty chat. The API checks the session belongs to the token's account, so a shared URL shows nothing to another account. The page reads the parameter with `useSearchParams` inside a `<Suspense>` boundary, without which `next build` fails to prerender it.

#### 14. Adapters for browser and vendor APIs · M6 · `shared/lib`, `shared/api`

**Problem.** `navigator.geolocation` uses callbacks, can hang, and can be denied. A Supabase client created in several places makes several sessions.

**Shape.**
- `shared/lib` exports `getLocation`, which wraps `getCurrentPosition` in a promise with a timeout. It resolves to `{ lat, lng }` or `null` and never rejects. `null` means the API uses the default areas. The position goes with one message and is kept nowhere.
- `shared/api` creates the one Supabase client from `shared/config`. Every other module imports it.

Tests replace the adapter, not the browser API: `ChatPage` takes `getLocation` as a prop with the real one as its default.

#### 15. Pure formatters · M6 · `entities/dish/lib`

**Problem.** Formatting prices and hours inside JSX hides edge cases such as an unknown price or a shift past midnight.

**Shape.** `formatPrice(min, max)` gives "40.000 – 55.000 đ" or "chưa rõ giá", and `formatShifts(hoursKnown, shifts)` gives the shifts or "chưa rõ giờ". Both are pure and unit-tested. `DishCard` only calls them. The Google Maps link arrives ready from the API as `mapsUrl`.

#### 16. Tokens and variants · M5 · `shared/ui`

**Problem.** A color or spacing typed as a literal in one component drifts from the rest, which `wiki/CONVENTIONS.md` rejects.

**Shape.** Design tokens are CSS variables read by the Tailwind theme. shadcn/ui components live in `shared/ui`, one folder each, and expose variants through `cva`. Slices pick a variant instead of passing classes for color or size. shadcn's `components.json` points its `ui` alias at `@/shared/ui`, so new components land there. The tokens themselves are decided in M5.

## 8. Patterns deliberately not used

| Pattern | Why not here |
| --- | --- |
| FSD's `processes` layer | Deprecated in FSD. Flows that span pages live in `_app` or in a page |
| Splitting every action into a feature up front | FSD 2.1's "pages first": a slice used by one page belongs in that page |
| Redux, Zustand, or React context for API data | TanStack Query is the server-state cache (pattern 3) |
| Apollo Client or urql | The stack chose TanStack Query with typed documents. No subscriptions or normalised cache needed |
| Data fetching in server components | The token lives in `localStorage`. Changing that needs `@supabase/ssr` and an ADR |
| Next.js route handlers or server actions as a backend for the frontend | The API is the only backend. A second server layer would split the rules |
| Barrel files beyond the public API | One `index.ts` per slice or shared part. Nested re-exports hide where code lives and invite cycles |
| Higher-order components and render props | Hooks cover the same reuse with less nesting |
| Mock Service Worker | Not in the stack. Tests stub `fetch` at the gateway, as the skeleton already does |

## 9. Testing by layer

| Layer | What | How |
| --- | --- | --- |
| `shared` | Gateway, `unwrap`, `messageFor`, `getLocation` | Unit. `fetch` stubbed with `vi.stubGlobal`, fake timers for timeouts |
| `entities` | `DishCard` and formatters; query hooks | Components with props; hooks under a fresh `QueryClient` with `fetch` stubbed |
| `features` | `ProfileForm` | Fill fields, submit, check the error text or the variables sent |
| `widgets` | `app-header` | Render with a stubbed session, check navigation and sign-out |
| `_pages` | Each page with its hooks | Render under a fresh `QueryClient`, stub `fetch`, check each view state |
| `_app` | Guards, QueryClient policy | Stub the session and `me`, check the redirect; check retry and sign-out rules |
| Import rules | Layers and public APIs | ESLint in CI |
| Critical flows | Login, onboarding, chat, choose, history, reload | Playwright, M7 |

Tests sit next to the code they test, inside the slice. Source today: `apps/frontend/src/app/page.test.tsx`, `apps/frontend/src/app/layout.test.tsx`, `apps/frontend/src/app/database-status-footer.test.tsx`, `apps/frontend/src/app/dishes/[id]/page.test.tsx`, `apps/frontend/src/lib/graphql-client.test.ts`, `apps/frontend/src/lib/error-messages.test.ts`.

## 10. Restructuring from the current layout

One pull request, R2 in `docs/roadmap.md`, before M5, so shadcn/ui is set up straight into `shared/ui`. No change in behaviour; every test passes before and after.

| Today | Target |
| --- | --- |
| `src/app/layout.tsx` | `app/layout.tsx` |
| `src/app/providers.tsx` | `src/_app/providers/AppProviders.tsx` and `src/_app/providers/index.ts` |
| `src/app/page.tsx` | `src/_pages/home/ui/HomePage.tsx`, re-exported by `app/page.tsx` |
| `src/app/page.test.tsx` | `src/_pages/home/ui/HomePage.test.tsx` |
| `src/graphql/app-info.graphql` | `src/_pages/home/api/app-info.graphql` |
| `src/app/dishes/[id]/page.tsx` | `src/_pages/dish/ui/DishPage.tsx`, re-exported by `app/dishes/[id]/page.tsx` |
| `src/app/dishes/[id]/page.test.tsx` | `src/_pages/dish/ui/DishPage.test.tsx` |
| `src/graphql/dish.graphql` | `src/_pages/dish/api/dish.graphql` |
| `src/app/layout.test.tsx` | `app/layout.test.tsx` |
| `src/app/database-status-footer.tsx` | `src/widgets/database-status/ui/DatabaseStatusFooter.tsx` and `src/widgets/database-status/index.ts`. A widget, because routes may import widgets and not features |
| `src/app/database-status-footer.test.tsx` | `src/widgets/database-status/ui/DatabaseStatusFooter.test.tsx` |
| `src/graphql/database-status.graphql` | `src/widgets/database-status/api/database-status.graphql` |
| `src/lib/graphql-client.ts` and its test | `src/shared/api/graphql-client.ts` and its test, exported from `src/shared/api/index.ts` |
| `src/lib/error-messages.ts` and its test | `src/shared/api/error-messages.ts` and its test, exported from `src/shared/api/index.ts` |
| `src/gql/` | `src/shared/api/gql/` |

Config that changes in the same pull request:

| File | Change |
| --- | --- |
| `tsconfig.json` | `paths: { "@/*": ["./src/*"] }` |
| `vitest.config.ts` | The same `@` alias under `resolve.alias` |
| `codegen.ts` | `documents: "src/**/*.graphql"`, output `src/shared/api/gql/` |
| `eslint.config.mjs` | Ignore `src/shared/api/gql/**`, add the layer rules from section 3 |
| `.github/workflows/ci.yml` | "Codegen drift" checks `apps/frontend/src/shared/api/gql` |
| `wiki/TESTING.md`, `wiki/operations/commands.md` | The new test path |

## Related

- [Architecture overview, arc42](README.md)
- [Backend architecture](backend.md)
- [Technical design](../technical-design.md)
- [Conventions](../../wiki/CONVENTIONS.md)
