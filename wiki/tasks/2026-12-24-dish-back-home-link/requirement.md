# dish-back-home-link

> [!SUCCESS] Agreed
> Created `2026-12-24` · Updated `2026-12-24` · Kind `feature`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes.
     Kind: the playbook /baozi-task picked, such as feature, fix, or refactor.
     /baozi-plan copies it into plan.md. The header has no Risk: /baozi-plan sets
     it in plan.md. -->

## What the client asked for

"feature: the dish page shows a link 'Back to home' to the home page. Frontend only, the dish page and its test. The base branch is dev. Take your recommendations; do not start a builder tab."

## What this actually means

A person who opens the address of one dish has no way to reach the home page except by editing the address, because no page links to another. The dish page must offer one way back: a link that reads "Back to home" and opens the home page. The way back is there whatever the page shows, including when the dish does not exist or cannot be loaded, which is when a visitor needs it most. Everything else the page shows and announces stays as it is.

```mermaid
flowchart TD
  A[Person opens the address of one dish] --> B[Loading, with Back to home]
  B --> C{Did an answer come back?}
  C -->|no, or a failure| D[The same alert as today, with Back to home]
  C -->|yes| E{Does the dish exist?}
  E -->|no| F[This dish does not exist, with Back to home]
  E -->|yes| G[Name and spice level, with Back to home]
  B --> H[Person follows Back to home]
  D --> H
  F --> H
  G --> H
  H --> I[The home page opens]
```

## Affected users and systems

- Anyone with the address of a dish: gains a way back to the home page, without signing in
- Frontend: the dish page changes, and the home page and the layout keep their behavior
- Backend API and database: unchanged

## Constraints

- C1: Frontend only. The backend, its schema, and the database do not change
- C2: Only the dish page and its test change, as the client named them
- C3: The work starts from `dev`, on a new branch of its own
- C4: No new dependency
- C5: The texts the dish page shows today, and how each is announced, as a status while loading and as an alert for a missing dish or a failure, stay the same

## Acceptance criteria

In each criterion, the content of the dish page is what the page itself renders, apart from the footer every page shares.

- [ ] AC1: For an existing dish, the content of the dish page holds exactly one link named "Back to home" whose address is `/`. The link comes before the dish's name and its spice level line, which stay as before
- [ ] AC2: Following the link from the dish page opens the home page, at the address `/`, checked by hand in a browser against the local stack
- [ ] AC3: While the answer is pending, the content of the dish page holds the same single link, before a status whose whole text is still "Loading…"
- [ ] AC4: When the dish does not exist, when the API refuses the id, and for every failure, the content of the dish page holds the same single link, then the same alert text as before, and nothing else: no raw error text, no dish name, and no spice level. The alert holds only its text, not the link

## Out of scope

- A link from the home page, or from any other page, to a dish page
- A header, a menu, or a way back on any other page
- Going back to the page the visitor came from: the link always opens the home page
- Vietnamese copy. The page's copy is English placeholder text until M6
- Visual design of the link, which milestone M5 decides
- Any change to the route table of `docs/technical-design.md` or to `docs/architecture/frontend.md`, as K1 says
- The home page, the layout, and the footer

## Areas of concern

- K1: The route table of `docs/technical-design.md` describes the page as "One dish's name and its spice level in words" and will not mention the link · Owner: project owner · Resolved: the line stays, since the client limits the change to the dish page and its test, and the line still names what the page is for
- K2: `PRODUCT.md` says the interface copy is Vietnamese, but the client gives the link's text in English · Owner: project owner · Resolved: "Back to home" as the client wrote it, like the rest of the page's English placeholder copy, which M6 translates

## Open questions

## Questions asked

- What is wanted? A link "Back to home" on the dish page that opens the home page (source: the request)
- Which parts change? The frontend only, the dish page and its test (source: the request)
- Which branch does the work start from? `dev` (source: the request)
- Who decides everything else? My recommendation, which the owner confirms with the yes to this file (source: the request)
- Who asked, and why now? The project owner asked, and gave no reason or deadline. The dish page reached `dev` on 2026-12-23 with a link to it left out of scope, and no page of the frontend links to another (source: the request, commit `454fdd9`, and `wiki/tasks/2026-12-23-dish-page/requirement.md`)
- In which states does the page show the link? In every state: loading, the dish, a missing dish, and a failure, since a visitor who finds no dish needs the way back most (source: recommendation)
- Is the link part of the status or the alert? No, it stands outside both, so a screen reader hears the same announcement as today (source: recommendation)
- Where does the link stand? Before the page's other content, in the same place in every state, so a keyboard or screen reader user reaches it first (source: recommendation)
- How is "opens the home page" checked? By hand in a browser against the local stack, since the project has no browser test setup (source: recommendation, and `wiki/TESTING.md`)
- What is the link's address? `/`, the home page, and never the page the visitor came from (source: recommendation)
- Which language is the text? English, "Back to home" as the client wrote it (source: the request, and recommendation for K2)
- Do the documents that describe the page change? No, as K1 says (source: recommendation)
- What does done look like, and what is not included? AC1 to AC4 and Out of scope (source: recommendation)

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [dish-page requirement](../2026-12-23-dish-page/requirement.md)
- [Structure the frontend with Feature-Sliced Design](../../decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
