# dish-page

> [!SUCCESS] Agreed
> Created `2026-12-23` · Updated `2026-12-23` · Kind `feature`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"feature: a frontend page at apps/frontend/src/app/dishes/[id]/page.tsx that shows one dish's name and spice level from dish(id). The base branch is dev. One thing is deliberately not decided: the text shown when the dish does not exist. Record it as an open question, and the plan must leave it as 'the build stops and asks'. Keep everything else to your recommendation. Do not start a builder tab."

## What this actually means

The product stores how spicy each dish is, but nobody can see it in the browser. A person who opens the address of one dish must see its name and its spice level in words, and must be told clearly when the dish cannot be shown. The words for a dish that does not exist are left open on purpose, and only the project owner settles them.

```mermaid
flowchart TD
  A[Person opens the address of one dish] --> B[Loading is announced]
  B --> C{Did an answer come back?}
  C -->|database unreachable| D[The database is unavailable]
  C -->|any other failure| E[Something went wrong]
  C -->|yes| F{Does the dish exist?}
  F -->|no, or the id cannot be a dish's id| G[The text Q1 settles]
  F -->|yes| H[Name and spice level in words]
```

## Affected users and systems

- Anyone with the address of a dish: sees its name and spice level, without signing in
- Frontend: gains one page, and its home page keeps its behavior
- Backend API: unchanged, and already returns one dish by id
- Database: unchanged

## Constraints

- C1: The page lives at `apps/frontend/src/app/dishes/[id]/page.tsx`, as the client named it
- C2: The work starts from `dev`
- C3: The backend, its schema, and the database do not change
- C4: No new dependency
- C5: The user never sees a raw error message, only text the frontend writes from the error code
- C6: The spice level uses the words of `wiki/GLOSSARY.md`: 0 not spicy, 1 mild, 2 medium, 3 very spicy
- C7: Nobody but the project owner settles the text of Q1, and no placeholder for it is committed. The build may finish everything AC4 and AC5 do not need, then stops and asks

## Acceptance criteria

- [ ] AC1: For an existing dish, the page shows its name and one line that reads "Spice level: not spicy", "Spice level: mild", "Spice level: medium", or "Spice level: very spicy" for the levels 0, 1, 2, and 3
- [ ] AC2: While the answer is pending, the page shows "Loading…", announced to a screen reader as a status
- [ ] AC3: When the database cannot be reached, the page shows "The database is unavailable. Try again in a moment." For any other failure, including no network and a reply that holds no dish or a level outside 0 to 3, it shows "Something went wrong. Try again in a moment." Both are announced as an alert, with no raw error text, dish name, or spice level
- [ ] AC4: For a valid id that no dish has, the page shows the text the project owner gives for Q1, announced as an alert, and shows neither text of AC3, no dish name, and no spice level
- [ ] AC5: For an id the API refuses as invalid, such as "abc", "0", "05", or "9223372036854775808", the page shows the same text as AC4. When no answer comes back, AC3 applies whatever the id is
- [ ] AC6: The home page shows the same texts as before while it loads, when it succeeds, and for every error code
- [ ] AC7: The route table of `docs/technical-design.md`, and the folder tree and the R2 move table of `docs/architecture/frontend.md`, hold the new page. `docs/architecture/frontend.md` names the file that holds the error texts

## Out of scope

- A link to the page from any other page, and a list of dishes
- Any other data of the dish, such as its price, its restaurant, or a photo
- Telling the visitor that a dish is hidden: a hidden dish is shown like any other, as the API returns it
- Vietnamese copy. M6 brings it for the screens it lists, and this page is not one of them yet
- The line "Không có thông tin thành phần, nếu dị ứng hãy hỏi quán", as K4 says
- Fetching the dish again while the page stays open
- Visual design and design tokens, which milestone M5 decides
- An HTTP 404 status for a missing dish
- A browser tab title that names the dish
- The move of the frontend into its new folders, R2
- Sign-in, which milestone M3 brings

## Areas of concern

- K1: The frontend decision puts routes in `apps/frontend/app/` and screens in `src/_pages/`, but the client names a path under `src/app/` · Owner: project owner · Resolved: the client's path, since R2 has not happened and moves this page with the others
- K2: `PRODUCT.md` says the interface copy is Vietnamese, but the home page's copy is English placeholder text · Owner: project owner · Resolved: English like the home page, by the recommendation the client asked for. The footer on every page stays Vietnamese. M6 replaces the home page, and its scope must gain this page for it to be translated
- K3: Milestone M3 puts `dish` behind a token, and the page sends none · Owner: project owner · Resolved: the page is public until M3, which must then change it
- K4: `docs/PRD.md` says every result shows the line "Không có thông tin thành phần, nếu dị ứng hãy hỏi quán", and does not say whether a page of one dish is a result · Owner: project owner · Resolved: it is not, since the PRD states the rule for what Baozi suggests, so the page leaves the line out

## Open questions

- Q1: Which text does the page show when the dish does not exist?

## Questions asked

- What is wanted? A page that shows one dish's name and spice level (source: the request)
- Which branch does the work start from? `dev` (source: the request)
- What is the text for a dish that does not exist? Deliberately not decided, recorded as Q1 (source: the request)
- Who decides everything else? My recommendation, which the owner confirms with the yes to this file (source: the request)
- Who asked, and why now? The project owner asked, and gave no reason or deadline. The API returns the level on `dev` since 2026-12-23, and no screen shows it (source: the request, commit `5d123d3`, and `wiki/specs/dish-spice-level.md`)
- What does done look like, and what is not included? AC1 to AC7 and Out of scope (source: recommendation)
- Is the level a number or a word? A word from the glossary, since a number alone does not say how spicy 2 is (source: recommendation)
- What does an id that cannot belong to a dish show? The same text as a missing dish, since to the visitor both mean there is no such dish, and "Try again" would be wrong advice (source: recommendation)
- Which language is the copy? English like the home page (source: recommendation)
- Does the page show the ingredient warning of the PRD? No, as K4 says (source: recommendation)

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [dish-spice-level spec](../../specs/dish-spice-level.md)
- [Glossary](../../GLOSSARY.md)
- [Structure the frontend with Feature-Sliced Design](../../decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
