# dish-page-title

> [!SUCCESS] Agreed
> Created `2026-12-25` · Updated `2026-12-25` · Kind `feature`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"feature: trang món (/dishes/[id]) hiện tên món ở tiêu đề tab trình duyệt, để người mở nhiều tab phân biệt được các món. Hiện mọi tab đều cùng một tiêu đề. Trả lời bằng tiếng Việt."

## What this actually means

Every tab of the product is titled "baozi-food", so a person who opens several dishes in several tabs cannot tell which tab holds which dish. Once the page of a dish shows the dish, its tab must be titled with the dish's name. A tab that shows no dish keeps the title "baozi-food".

```mermaid
flowchart TD
  A[Person opens the address of one dish] --> B[Loading: the tab reads baozi-food]
  B --> C{Does the page show the dish?}
  C -->|yes| D[The tab reads the dish's name, then baozi-food]
  C -->|an error text| E[The tab reads baozi-food]
  C -->|the dish does not exist| E
  D -->|Back to home| F[The home page: the tab reads baozi-food]
```

## Affected users and systems

- Anyone who opens the page of a dish: reads the dish's name on the tab
- Frontend: the dish page changes, and the home page keeps its title
- Backend API and database: unchanged, since the API already returns the name

## Constraints

- C1: The backend, its schema, and the database do not change
- C2: No new dependency
- C3: The title holds the name the page's heading shows, and the product's name in lowercase, "baozi-food"
- C4: The dish page shows the same texts as before in every state

## Acceptance criteria

- [ ] AC1: For an existing dish, once the page shows its name, the tab title reads "<name> · baozi-food", such as "Phở bò · baozi-food"
- [ ] AC2: While the page shows "Loading…", an error text, or the text for a dish that does not exist, the tab title reads "baozi-food". The title follows what the page shows, so it also reads "baozi-food" while the page asks again after a failure, and never holds the name of a dish opened earlier in the same tab
- [ ] AC3: Two tabs open on two dishes with different names show two different titles, each starting with its own dish's name
- [ ] AC4: The home page's tab title reads "baozi-food", also once it is shown after a person follows "Back to home" from a dish's page
- [ ] AC5: The route table of `docs/technical-design.md` says the dish page titles the tab with the dish's name

## Out of scope

- A title of their own for the other pages
- The dish's name in the HTML the server sends, so in a link preview or a search engine's result
- Telling apart two dishes with the same name
- Shortening a long name: the browser cuts the title to the tab's width
- Vietnamese copy and the language of the document, which M6 brings

## Areas of concern

- K1: A title in the server's HTML needs the server to fetch the dish, but milestone M3 puts `dish` behind a token the browser keeps · Owner: project owner · Resolved: the title is set in the browser, and is absent from the server's HTML

## Open questions

## Questions asked

- What problem is being solved? Every tab has the same title, so a person with several dishes open cannot tell them apart (source: the request)
- What is the title today? "baozi-food" for every page, set once in `apps/frontend/src/app/layout.tsx` (source: the code)
- Does the backend change? No, the API already returns the name (source: `apps/frontend/src/graphql/dish.graphql`)
- Does the request contradict an earlier decision? No. The task `2026-12-23-dish-page` left a tab title out of its scope on purpose (source: its `requirement.md`)
- Which text does the tab of a dish show? "<name> · baozi-food", the name first so it stays readable in a narrow tab (source: recommendation, accepted by the owner on 2026-12-25)
- What does the tab show while loading, on an error, or for a dish that does not exist? "baozi-food", and never the name of a dish the page does not show (source: recommendation, accepted by the owner on 2026-12-25)
- Must the name be in the HTML the server sends, for a link preview or a search result? No. The title changes in the browser once the dish is shown, which is enough to tell tabs apart (source: recommendation, accepted by the owner on 2026-12-25)
- Who asked, and is there a deadline? The project owner asked, with no deadline (source: recommendation, accepted by the owner on 2026-12-25)
- A name with spaces at its ends, or an empty name: the browser collapses spaces in a title, so the tab may differ slightly from the heading. Accepted, since it does not stop anyone telling tabs apart (source: the fresh reader, left as it is)

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [dish-page requirement](../2026-12-23-dish-page/requirement.md)
- [Glossary](../../GLOSSARY.md)
- [Structure the frontend with Feature-Sliced Design](../../decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
