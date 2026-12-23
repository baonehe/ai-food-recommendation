# Review brief of dish-page

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Round `1`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

Anyone who opens `/dishes/<id>` now sees that dish's name and its spice level in words, or one clear message when the dish cannot be shown. The home page keeps its texts, which moved to a file that both pages use, and the backend does not change.

```mermaid
flowchart TD
  A["Browser opens /dishes/id"] --> B["Page shows Loading…"]
  B --> C["Page asks the API for dish(id)"]
  C --> D{"What came back?"}
  D -->|"a dish with a level from 0 to 3"| E["Name, and Spice level: not spicy, mild, medium, or very spicy"]
  D -->|"NOT_FOUND or BAD_REQUEST"| F["This dish does not exist."]
  D -->|"DATABASE_UNAVAILABLE"| G["The database is unavailable. Try again in a moment."]
  D -->|"any other code, no answer in 10 seconds, no dish, or another level"| H["Something went wrong. Try again in a moment."]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Does the page recover by itself after an error? → No · `request` returns a failure as a normal result and `staleTime` is `Infinity`, so the message stays until a reload, which is likely when the free Render plan has to wake an idle backend.
- (!) Will the page keep working when sign-in arrives? → Not without changes · M3 puts `dish` behind a token and this page sends none, so the M3 row of `docs/roadmap.md` now says the page changes in the same milestone.
- (!) Can a visitor open a dish that an import has hidden? → Yes · `get_dish` reads by id alone and the page does not mark the dish as hidden, which the requirement puts out of scope.
- Can a dish name run a script in the page? → No · React renders the name as text, and the live run with `<img src=x onerror=alert(1)>` in a name found no image and no dialog.
- Does the home page show anything different? → No · the two texts moved unchanged into `messageFor`, and the home page's own tests pass without an edit.
- Was it tried in a real browser? → Yes, locally · the developer ran `live/drive.mjs` on 2026-12-23, and its five logs end with `RESULT pass`. This review read the logs and did not run the script again.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### One state instead of several flags

A screen can hold separate flags such as "loading", "error", and "data", and then has to handle combinations that make no sense. A single state with a fixed list of cases can only be in one of them at a time.

`toState` turns the API's result into `loading`, `value`, `notFound`, or `error`, and the page renders one branch for each. A reply with no dish, or with a level that is not 0, 1, 2, or 3, becomes `error`, so a half-valid dish never reaches the screen.

### Writing the message from the error code

An API error can carry internal detail in its message. A client that reads only a short code and picks its own text cannot show that detail by accident.

`request` keeps the code and drops the message. `messageFor` in `apps/frontend/src/lib/error-messages.ts` looks the code up in a `Map` and falls back to "Something went wrong. Try again in a moment." With a `Map`, a code such as `constructor` cannot match a built-in property, and a test covers that. The missing-dish text stays in the page, because only this page uses it.

### Asking even when the browser says it is offline

By default, TanStack Query pauses a request while the browser reports that it is offline, so a page can stay on its loading text.

The page sets `networkMode: "always"`, as the database status footer does. The request then runs, fails, and becomes the generic message, and a test with `onlineManager` set to offline covers it.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

A person who has a dish's address can read its spice level in the browser, which only an API client could do before. No other page links to it yet.

```mermaid
flowchart LR
  subgraph Before
    A1["Spice level stored for each dish"] --> A2["Only an API client can read it"]
  end
  subgraph After
    B1["Spice level stored for each dish"] --> B2["Person opens /dishes/id"]
    B2 --> B3["Name and spice level in words"]
    B2 --> B4["One message when the dish cannot be shown"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- A missing dish answers with HTTP 200, not 404, because the page asks for the dish in the browser. A search engine or a monitor cannot tell it from a real dish by the status.
- `BAD_REQUEST` always reads as "This dish does not exist." The API sends the same code when it refuses the query itself, so a frontend deployed before a backend that has `dish` would say that every dish is missing.
- An open page keeps the level it first read. After an import changes the level, the visitor sees the old one until a reload.
- The copy is English placeholder text, while the footer on the same page is Vietnamese. The M6 row of `docs/roadmap.md` now includes this page.
- The page sits in `src/app/`, not in the Feature-Sliced folders the project has decided on, so R2 has to move it with its test and its query. The move table in `docs/architecture/frontend.md` lists them.
- The test helper `respondWith` is a copy of the one in the home page's test. It is the review's only open finding, a 🟢.
- Three things are not checked: the cause of the "1 Insight" badge of `next dev` in the screenshots, the codegen drift, and the production build. CI runs the last two.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-23: Show "This dish does not exist." for a missing dish. The project owner left this text open in the requirement and gave it when starting the build.
- 2026-12-23: Show the same text for an id that cannot belong to a dish, such as "abc" or "05", because "Try again" would be wrong advice there.
- 2026-12-23: Fetch in the browser with TanStack Query, not on the server. A server fetch could give a real 404, but the frontend container cannot reach the API at the address it has today.
- 2026-12-23: Keep the page public until M3, in English until M6, and at the path the client named until R2.
- 2026-12-23: Leave out the PRD's ingredient warning, because the PRD states it for what Baozi suggests and this page suggests nothing.
- 2026-12-23: Read the id with `use(params)`, as the Next.js documentation shows for a client page. The build chose this without asking.
- 2026-12-23: Name the future folder `_pages/dish` in the R2 move table. The build chose this without asking.
- 2026-12-23: Drive the live check with a script that starts headless Chrome on a temporary profile, after the owner refused `browser-use` and the developer's own Chrome. The owner approved temporary rows in the local database, and `levels.log` and `loading.log` show them deleted.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** Turn a result into one state when a screen shows exactly one of several outcomes, and each outcome has its own text.
- **Where it stops.** Returning failures as normal results hides them from TanStack Query, so its retries never start. A screen that should recover by itself needs errors that are thrown, which `docs/architecture/frontend.md` plans for M6 with `unwrap`.
- **To practise.** On a local checkout, remove `networkMode: "always"` from the dish page, predict which case of `apps/frontend/src/app/dishes/[id]/page.test.tsx` fails and what the page shows instead, run the file to check, and undo the edit.

Keywords: `discriminated union` · `TanStack Query networkMode` · `React use`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Review](review.md)
- [Requirement](requirement.md)
- [Plan](plan.md)
- [Progress, with the choices made without asking](progress.md)
- [Test report](test-report.md)
- [dish-spice-level spec](../../specs/dish-spice-level.md)
