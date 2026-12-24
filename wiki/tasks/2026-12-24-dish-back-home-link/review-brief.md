# Review brief of dish-back-home-link

> [!NOTE] Draft
> Created `2026-12-24` · Updated `2026-12-24` · Round `4`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

The dish page now renders one link "Back to home" to `/` before its content in every state, and it asks the API again when a visitor comes back to a dish page whose cached result is not a dish.

```mermaid
flowchart TD
  A["The dish page mounts"] --> B["Render the link Back to home, to /"]
  B --> C{"What does the cache hold for this id?"}
  C -->|"nothing"| D["Send a request, show the status Loading…"]
  C -->|"a dish"| E["Send no request, show the name and the spice level"]
  C -->|"anything else"| F["Send a request, show the status Loading… in place of the old alert"]
  D --> G{"What came back?"}
  F --> G
  G -->|"a dish"| E
  G -->|"NOT_FOUND or BAD_REQUEST"| H["Alert: This dish does not exist."]
  G -->|"any other failure"| I["Alert with the text of messageFor"]
  H --> J["The tab comes back into view"]
  I --> J
  J --> K["Send a request, keep the alert on screen"]
  K --> G
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- Is the way back there when the dish is missing or the API gives no answer? → Yes · `Page` renders the link once before `Content` whatever the state is, at `apps/frontend/src/app/dishes/[id]/page.tsx:77-80`, and `expectOnlyAlert` requires exactly one link named "Back to home" with `href="/"` in every missing-dish and failure test.
- Does the link change what a screen reader hears from the status or the alert? → No · the link sits in a paragraph of its own outside both, and the tests compare the whole `textContent` of the status with "Loading…" and of the alert with the text it had before.
- (!) Does following the link open the home page? → Yes, once · `live/click.log`, `live/keyboard.log`, and `live/missing.log` each record a PASS for reaching `/` by a click or by Enter at 02:32 UTC, before the three fix rounds, while `test-report.md` still lists AC2 as "no test" and its Live check section is empty.
- (!) Was the new request after a visitor comes back seen in a browser? → No · `review.md` lists it under Not checked, since the tests render the page twice on one shared `QueryClient` and switch `focusManager`, and nothing shows whether the App Router mounts the dish page again on the browser's Back button.
- (!) Can the home page still show an old failure after the link? → Yes · `apps/frontend/src/app/page.tsx:32` keeps `staleTime: Infinity` on `appInfo`, so a failure it cached shows again with no new request when the visitor reaches it through the link within the 5 minutes the cache keeps an unused result, which C2 and the owner's answer to Q1 leave to M6.
- (!) Does the test report cover the code that will merge? → Not all · `test-report.md` counts 20 tests in the dish page's test file within its full run of 357, the file now runs 26, and `review.md` records only a run of that one file, 26 of 26, after the fixes.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Navigation inside the running app with `next/link`

`Link` of `next/link` renders an `<a href>` and handles the click itself. Next.js swaps the page inside the running app and loads no new document, so the layout above the page stays mounted with everything it holds.

`page.tsx:78` renders `<Link href="/">Back to home</Link>`, the only import of `next/link` under `apps/frontend/src`. The root layout wraps every page in `Providers` at `apps/frontend/src/app/layout.tsx:15`, and `Providers` holds one `QueryClient` in `useState` at `apps/frontend/src/app/providers.tsx:7`. Before this change no page linked to another, so that client never outlived a page. Now it and its cache live on from the dish page to the home page and back, which is what the three fix rounds answer. `plan.md` records that the presets of `apps/frontend/eslint.config.mjs:6-7` fail a plain `<a href="/">` at lint.

### A stale time chosen from the result

In React Query, `staleTime` says how long a cached result counts as fresh. A fresh result is shown with no request. A stale one is shown and asked again when a component mounts or the tab comes back into view. The option takes a number or a function of the query.

`request` never throws. It returns `{ code }` for every failure, at `apps/frontend/src/lib/graphql-client.ts:20-41`, so React Query caches a failure as data, the same as a dish. `page.tsx:67-68` passes a function that returns `Infinity` when `toState(query.state.data).status` is `value` and `0` otherwise. A dish shown once is never asked again. A failure, a missing dish, and a reply with a null dish are asked again. `apps/frontend/src/app/database-status-footer.tsx:47` already passes a function as `staleTime`.

### Telling the request of a mount from a later one

`useQuery` returns `isFetching`, which is true while any request for the query runs, and `isFetchedAfterMount`, which is true once a result has arrived since this component mounted. Read together, they separate the request a mount starts over an old cached result from a request that starts later.

`page.tsx:72-73` sets `askingAgain` to `isFetching && !isFetchedAfterMount && state.status !== "value"`, and line 80 passes `{ status: "loading" }` to `Content` while it is true. Only the request a mount starts over a cached result that is not a dish shows "Loading…" in place of the old alert, for at most the 10 000 ms of `DEFAULT_TIMEOUT_MS` at `graphql-client.ts:12`. A request that starts when the tab comes back into view finds `isFetchedAfterMount` already true and leaves the alert on screen.

### Tests that compare the whole text

`toHaveTextContent` passes when an element's text contains the given string. Comparing `textContent` with `toBe` passes only when the text is exactly that string, so it also fails on anything extra.

`expectOnlyAlert` at `apps/frontend/src/app/dishes/[id]/page.test.tsx:67-71` requires the alert's `textContent` to be the given text, exactly one link through `expectOneHomeLink` on line 60, and `document.body.textContent` to be "Back to home" followed by that text. A link inside the alert, a second link, a raw error text, a dish name, or a spice level fails it. The same check fixes the link's place before the content.

### A return visit rebuilt in a test

React Query keeps its results in a `QueryClient`. A test that renders a page twice with the same client stands in for a visitor who leaves the page and comes back inside the same running app. `focusManager` is the object React Query asks whether the window has focus, and a test can set it.

`renderPage` on line 50 now takes the client as a second parameter. The three cases of `asks again when the visitor comes back to a dish page after %s` render the page, wait for the alert, call `cleanup()`, answer the next request with a dish, render again on the same client, and expect the heading, no alert, and one request. `keeps the alert while it asks again when the tab comes back into view` calls `focusManager.setFocused(false)` and then `true` on lines 259-260 while the next request stays pending, and expects one request, the alert, and no status. `afterEach` resets it with `focusManager.setFocused(undefined)` on line 82.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

A visitor on a dish page can now reach the home page through a link instead of editing the address, and a dish page that showed an alert asks again when the visitor comes back to it.

```mermaid
flowchart LR
  subgraph Before
    direction TB
    B1["Visitor opens the address of a dish"] --> B2["Loading…, the dish, or an alert"]
    B2 --> B3["The page holds no link"]
    B3 --> B4["Visitor edits the address to reach the home page"]
  end
  subgraph After
    direction TB
    A1["Visitor opens the address of a dish"] --> A2["Back to home, then Loading…, the dish, or an alert"]
    A2 --> A3["Visitor follows Back to home"]
    A3 --> A4["The home page opens at /"]
    A4 --> A5["Visitor comes back to the dish page in the same tab"]
    A5 --> A6{"What did the page show?"}
    A6 -->|"a dish"| A7["The dish shows at once, with no request"]
    A6 -->|"an alert"| A8["Loading…, then the answer of a new request"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- A result that is not a dish now costs one request on every mount and each time the tab comes back into view, where `staleTime: Infinity` sent none. It shows when a visitor leaves `/dishes/404` open and switches tabs: each return sends a request for a dish that does not exist.
- A visitor who comes back to a dish page that showed an alert sees "Loading…" first. When the API still fails, the same alert renders again and is announced a second time, after up to 10 s.
- A request the tab starts on coming back into view shows no sign that it runs. It shows when the API has recovered: the old alert stays until the reply lands, up to 10 s.
- The home page keeps `staleTime: Infinity`, so it shows a cached `appInfo` failure again when it is reached through the link within 5 minutes of the visitor leaving it, until a reload. The owner left it to M6.
- The tests see the link's `href` and never the navigation, because Vitest loads a build of `Link` with no router mounted, as `plan.md` says. The navigation rests on the browser run of 02:32 UTC.
- `plan.md` expects `Link` to prefetch the home route in production when the link is in view, one extra request for each visit of a dish page. No run measured it.
- The exact text check of `expectOnlyAlert` fixes the link's place before the content, so a later task that moves the link has to change that helper.
- The route table of `docs/technical-design.md` does not mention the link, and the link's text stays English until M6, as K1 and K2 of `requirement.md` resolve.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-24: The link shows in every state, before the page's other content and outside the status and the alert, so a visitor who finds no dish has the way back and a screen reader hears the same announcement as before.
- 2026-12-24: The link lives inside the page and not in a layout of the dish route, because C2 limits the change to the page and its test, and a layout needs two more files.
- 2026-12-24: The trusted autonomy level approved the plan without asking, because the plan is small.
- 2026-12-24: The four returns moved into a `Content` component in the same file, so `Page` renders the link once before it.
- 2026-12-24: The tests compare the whole `textContent` with `toBe`, because `toHaveTextContent` would pass with the link inside the status or the alert.
- 2026-12-24: The browser run uses `live/drive.mjs`, which starts a headless Chrome, inserts one restaurant, id 990001, and one dish, id 990010, and deletes both when it ends. The developer ran its five groups and said not to run it again, so the five logs of 02:32 UTC, each ending `RESULT pass`, stand as the browser run of item 1.
- Round 1: The owner answered Q1: fix the cached failure on the dish page now, test first, and leave the home page to M6. `staleTime` became a function, so a reply with a null dish asks again too, which the review's fix did not name.
- Round 2: While the request of a mount runs over a cached result that is not a dish, the page shows "Loading…" and not the old alert.
- Round 3: Only the request of a mount shows "Loading…". The fix reads `isFetchedAfterMount` and keeps the request on the tab's return, where the review also offered `refetchOnWindowFocus: false`.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A query function that returns a failure as data makes React Query cache the failure like a success. Once pages link to each other and share one `QueryClient`, a `staleTime` function that reads the result keeps a success and asks again after a failure.
- **Where it stops.** The fix covers one query on one page. The home page's `appInfo` query still caches a failure with `staleTime: Infinity`. An alert on a tab that stays in view is not asked again on a timer, because the query sets no `refetchInterval` and `request` throws nothing for React Query to retry.
- **To practise.** Write the home page's version of `asks again when the visitor comes back to a dish page after %s`: render `apps/frontend/src/app/page.tsx` on a shared `QueryClient` with a failing `fetch`, call `cleanup()`, render again, and expect a second request. Line 32 of that page keeps the cached failure fresh, so read why the test fails before M6 changes it.

Keywords: `next/link` · `staleTime` · `isFetching` · `isFetchedAfterMount` · `refetchOnWindowFocus` · `focusManager` · `textContent`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Review](review.md)
- [Requirement](requirement.md)
- [Plan](plan.md)
- [Progress](progress.md)
- [Test report](test-report.md)
