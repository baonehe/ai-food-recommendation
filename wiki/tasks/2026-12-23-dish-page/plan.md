# Plan for dish-page

> [!SUCCESS] Approved
> Created `2026-12-23` · Updated `2026-12-23` · Kind `feature` · Risk `medium` · Requirement `595923559 7265`

<!-- `baozi task-advance` writes the status line from state.yml, Approved once
     the user approves the plan. Set Updated whenever this file changes. -->

## Agreed scope

The yes that approves this plan also agrees this scope.

- Create: `apps/frontend/src/app/dishes/[id]/page.tsx`, `apps/frontend/src/app/dishes/[id]/page.test.tsx`, `apps/frontend/src/graphql/dish.graphql`, `apps/frontend/src/lib/error-messages.ts`, `apps/frontend/src/lib/error-messages.test.ts`
- Modify: `apps/frontend/src/app/page.tsx`, `apps/frontend/src/gql/graphql.ts`, `apps/frontend/src/gql/gql.ts`, `docs/technical-design.md`, `docs/architecture/frontend.md`, `docs/architecture/README.md`, `docs/roadmap.md`, `tests/test_ci_workflow.py`
- In scope: one public page that shows a dish's name and its spice level in words, its loading, error, and missing-dish states, the error texts shared with the home page, and the documents that list the page
- Out of scope: the backend, its schema, and the database, a link to the page, any other data of a dish, Vietnamese copy, visual design, an HTTP 404, a tab title, and the R2 move

## Options considered

### Option A: `client page with TanStack Query`

The page is a client component. It reads the id with `use(params)`, asks for the dish through `useQuery` and the existing `request` function, and turns the result into one state. It costs an HTTP 200 for a missing dish, and its tests must render inside an awaited `act`, which no test here does yet.

### Option B: `server page that fetches before it renders`

The page is an async server component that awaits `params`, fetches the dish on the server, and calls `notFound()` for a missing one, which gives a real 404. It costs a second API address, because `NEXT_PUBLIC_API_URL` is `http://localhost:<port>`, which the frontend container cannot reach, and a second way to fetch beside the one `wiki/decisions/2026-11-03-use-graphql.md` chose.

### Recommendation

Option A, because the use-graphql decision says the frontend calls the API through TanStack Query, and Option B needs new configuration to reach the API at all.

## Breakdown

The data shape comes first. The page holds one `State`, never loose flags:

| `status` | Carries | Comes from |
| --- | --- | --- |
| `loading` | nothing | No result yet |
| `value` | `name`, `spiceLevel` as a word | A dish with a name and a level from 0 to 3 |
| `notFound` | nothing | The codes `NOT_FOUND` and `BAD_REQUEST`, from item 4 on |
| `error` | `code` | Any other code, and `UNKNOWN_ERROR` for a null dish or a level outside 0 to 3 |

1. Show the dish. Add the `Dish` query, which takes `$id: ID!` and returns `name` and `spiceLevel`, run codegen, and add the page with its `loading` and `value` states. The query key is `["dish", id]` and `staleTime` is `Infinity`, as on the home page, and `networkMode` is `"always"`, as in the footer, so an offline browser gets an answer. The level becomes a word through a `Map`, and the name is an `h1` with `lang="vi"`, rendered as text. The tests cover the four levels, the pending request, the query and the `id` variable sent, and a name that holds HTML. The item ends with a run in the browser: `/dishes/<id>` of a dish in the local database shows its name and level (AC1, AC2)
2. Show the failures. Move `ERROR_MESSAGES` and `FALLBACK_MESSAGE` from the home page into `messageFor(code: string): string` in `src/lib/error-messages.ts`, use it on both pages, and add the `error` state. The tests cover `DATABASE_UNAVAILABLE`, an unknown code, no network, an offline browser through `onlineManager`, no network with the id "abc", a null dish, and the levels -1, 4, and null, each with no raw text, name, or level on the page. The home page tests stay unchanged and guard AC6 (AC3, AC5, AC6)
3. Record the page in the documents. Add `/dishes/[id]` to the route table of `docs/technical-design.md`. In `docs/architecture/frontend.md`, add the page to the folder tree, add the page, its test, its query, and the error texts with their test to the R2 move table, and point both the "Source today" line of the error texts and the `shared/api` line of the tree at `src/lib/error-messages.ts`. In the same file, name the page among the `_pages` slices, the components that keep the result-object style, and the test files of today. In `docs/roadmap.md`, add to M3 that this page must change when `dish` goes behind a token, and to M6 that this page gets Vietnamese copy. In `docs/architecture/README.md`, add the page to the debt row of the English copy. The test reads the four documents (AC7)
4. Show the missing dish. Stop and ask the project owner for the text of Q1 before writing the test or the code. Until then these two codes show the fallback text of item 2, and the task is not handed over. Then add the `notFound` state with that text for `NOT_FOUND` and `BAD_REQUEST`, announced as an alert (AC4, AC5)

## Proof

- AC1 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the name and the spice level in words for level %i`, with a run of `/dishes/<id>` in the browser against the local stack
- AC2 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::announces Loading… as a status while the request is pending`
- AC3 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows an alert and no dish when the request fails with %s`, with `::shows an alert and no dish when the reply holds %s`
- AC4 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the missing-dish text when no dish has the id`
- AC5 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the missing-dish text when the API refuses the id`, with `::shows the generic text when no answer comes back for an invalid id`
- AC6 → `apps/frontend/src/lib/error-messages.test.ts::returns the exact text for %s`, with the unchanged `apps/frontend/src/app/page.test.tsx`
- AC7 → `tests/test_ci_workflow.py::DishPageDocsTest.test_the_documents_hold_the_dish_page`

## Constraints met

- C1 → the page file is at the client's path (item 1)
- C2 → the branch `feat/dish-page` starts at the head of `dev`, `3981996` (item 1)
- C3 → no file under `apps/backend/` is in scope, and the page uses the existing `dish` field (item 1)
- C4 → only `react`, `@tanstack/react-query`, and the existing `request` are imported (item 1)
- C5 → `request` drops the message, and `messageFor` writes the text from the code (item 2)
- C6 → the `Map` from level to word holds the four words of the glossary (item 1)
- C7 → item 4 comes last and waits for the owner's answer before its test and its code (item 4)

## Open questions answered

- Q1 → the build stops and asks

## Files to touch

<!-- scope:begin -->
- `apps/frontend/src/app/dishes/[id]/page.tsx`: the new page
- `apps/frontend/src/app/dishes/[id]/page.test.tsx`: its tests
- `apps/frontend/src/graphql/dish.graphql`: the `Dish` query, with `name` and `spiceLevel`
- `apps/frontend/src/gql/graphql.ts`: regenerated by codegen
- `apps/frontend/src/gql/gql.ts`: regenerated by codegen
- `apps/frontend/src/lib/error-messages.ts`: the error texts, shared by the two pages
- `apps/frontend/src/lib/error-messages.test.ts`: its tests
- `apps/frontend/src/app/page.tsx`: uses the shared error texts
- `docs/technical-design.md`: the route table
- `docs/architecture/frontend.md`: the folder tree, the move table, and where the error texts live
- `docs/architecture/README.md`: the debt row of the English copy names the page
- `docs/roadmap.md`: the M3 and M6 rows name what each must change on the page
- `tests/test_ci_workflow.py`: the test that the documents hold the page
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/app/page.tsx:8-53`: the `State` union, `toState`, `useQuery`, and the `status` and `alert` roles
- `apps/frontend/src/app/page.test.tsx:17-52`: the `fetch` and environment stubs, the fresh `QueryClient`, and the cleanup
- `apps/frontend/src/app/page.test.tsx:84-92`: the check that the query sent is the one in the `.graphql` file
- `apps/frontend/src/app/database-status-footer.tsx:50`: `networkMode`
- `apps/frontend/src/app/database-status-footer.test.tsx:135-160`: the offline case. Line 97 of the same file resets `onlineManager`
- `apps/frontend/src/lib/graphql-client.test.ts:45-61`: the check of the variables sent
- `apps/frontend/src/app/page.test.tsx:228-239`: the case of a code that is an object property name, for `messageFor`
- `apps/frontend/src/graphql/app-info.graphql:1-5`: the layout and naming of a query file
- `tests/test_ci_workflow.py:110-130`: `section`, and a test that a document holds a line. Run it with `python3 tests/test_ci_workflow.py`
- `.github/workflows/ci.yml:38-42`: the codegen command, `docker compose exec -T -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`

No test here renders a page that reads a promise. A probe on 2026-12-23 with the installed react and vitest showed that a plain `render` leaves the page empty, and `await act(async () => { render(…) })` shows it, with no `Suspense` boundary.

## Blast radius

The change is safe because `messageFor` returns the texts the home page shows today. Unproven until item 2 runs its test of the exact texts.

- `apps/frontend/src/app/page.tsx`: the only user of `ERROR_MESSAGES` and `FALLBACK_MESSAGE`, which are not exported. Read, and its tests stay unchanged
- `apps/frontend/src/app/layout.tsx`: wraps the new page in `Providers` and the footer with no change. Read
- `apps/frontend/src/app/database-status-footer.tsx`: uses `request` and the generated types, not the error texts. Codegen only adds exports to those types. Read
- `tests/test_ci_workflow.py`: its present cases read the "GraphQL contract" section of `docs/technical-design.md`, and item 3 changes only the "Frontend" section. Read

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Base: `dev`
- Questions the build may raise: Q1, the text for a dish that does not exist, which has no answer yet. The build stops at item 4 and asks

## Test seams

- The rendered page with `fetch` stubbed: catches a wrong state, text, role, query, or variable. Misses a backend that answers differently, which `apps/backend/tests/test_graphql_dish.py` covers, and Next.js passing the id from the address, which only a run in the browser shows
- `messageFor` called directly: catches a changed text or a code that matches a built-in property. Misses a page that does not call it
- The four documents read as text: catches a missing row. Misses a row that says the wrong thing
- The codegen drift check in CI: catches a query the schema does not hold. Misses a wrong level or text

## Abuse cases

- An id that is not a dish id, such as "abc" or a number above 9223372036854775807 → item 4
- A dish name that holds HTML, such as `<img src=x onerror=alert(1)>`, must appear as text → item 1
- An error whose message holds internal detail must not show it → item 2

## Risks

- Riskiest: item 1, no page here has a dynamic segment and no test renders a component that suspends. The probe under Patterns to mirror cleared the test side, and a run in the browser must still show that Next.js passes the id
- The build cannot finish without the owner, because item 4 waits for Q1
- An error stays on screen until a reload, because `request` returns an error as a result and `staleTime` is `Infinity`. The home page behaves the same, and `docs/architecture/frontend.md` changes both in M6. The likely trigger is the free Render plan, which stops an idle backend, so the first visit after a quiet period can time out after 10 seconds (`docs/deploy.md`)
- The API also answers `BAD_REQUEST` for a query its schema refuses, so a backend older than the `dish` field would make the page say the dish does not exist. The codegen drift check keeps the query and the schema of one commit in step
- After an import changes a level, a page that is already open keeps the old one until a reload
- M3 puts `dish` behind a token, and the frontend sends one only from M6. Unless M3 changes the page, every visitor sees "Something went wrong" from M3 to M6 (K3). Item 3 writes that duty into the M3 row of `docs/roadmap.md`
- R2 must also move this page and its query (K1)
- The page stays in English until M6, whose row in `docs/roadmap.md` gains it in item 3 (K2)
- Risk is `medium` because the home page depends on the texts that move, and its tests cover them

## Rollback

Two-way. Revert the pull request: no data, schema, or API changes, and no other page links to this one.

## Related

- [Requirement](requirement.md)
- [Use GraphQL](../../decisions/2026-11-03-use-graphql.md)
- [Frontend architecture](../../../docs/architecture/frontend.md)
