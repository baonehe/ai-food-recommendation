# dish-page-retry

> [!SUCCESS] Agreed
> Created `2026-12-30` · Updated `2026-12-30` · Kind `feature`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"Trang món ăn: khi tải món bị lỗi, người dùng phải tải lại cả trang mới thử lại được. Cho họ cách thử lại ngay trên trang."

## What this actually means

When the page of a dish fails to load the dish, it says "Try again in a moment." but shows no way to do so. A person who sees such a failure must be able to ask for the dish again on the page itself, still read why they have to, see that the new attempt is running, and end with the dish or with a failure they can try again.

```mermaid
flowchart TD
  A[The page fails to load the dish] --> B[Error text and the button Try again]
  B -->|press| C[Error text stays, the button reads Trying…]
  C --> D{What came back?}
  D -->|the dish| E[Name and spice level, no button]
  D -->|no such dish| F[This dish does not exist, no button]
  D -->|a failure, or no answer in 10 seconds| G[Error text of the new failure]
  G --> B
```

## Affected users and systems

- Anyone who opens the page of a dish while the dish cannot be loaded: tries again without a reload
- Frontend: the dish page changes, and the home page does not
- Backend API and database: unchanged

## Constraints

- C1: The backend, its schema, and the database do not change
- C2: No new dependency
- C3: The copy is English, like the rest of the page, until milestone M6 brings Vietnamese
- C4: The user never sees a raw error message
- C5: The page meets WCAG 2.2 AA, as `PRODUCT.md` asks, so the retry works with a keyboard and gives a screen reader the role of each message
- C6: The existing texts of the page do not change

## Acceptance criteria

- [ ] AC1: When the page shows "The database is unavailable. Try again in a moment." or "Something went wrong. Try again in a moment.", it also shows a button that reads "Try again"
- [ ] AC2: The page shows no such button while it shows the dish, "This dish does not exist.", or "Loading…"
- [ ] AC3: Pressing the button asks for the same dish again without reloading the page. Until the answer comes, the error text stays on screen and the button reads "Trying…", announced to a screen reader as a status
- [ ] AC4: When the new attempt succeeds, the page shows the dish's name and spice level, no error text, and the tab title "<name> · baozi-food", as after a normal load
- [ ] AC5: When the new attempt fails, the page shows the error text of the new failure, and the button reads "Try again" and can be pressed again, with no limit on the number of attempts. The text is announced as a new alert, also when it is the same text as before
- [ ] AC6: When the new attempt finds no such dish, the page shows "This dish does not exist." and no button
- [ ] AC7: Pressing the button while a request for the dish is already running, also one the page sent by itself, sends no further request. The button reads "Trying…" until that request ends
- [ ] AC8: The button works with Tab, Enter, and Space, and keeps the keyboard focus while it reads "Trying…". When the button disappears while it holds the focus, the focus moves to the dish's name or to "This dish does not exist.". In every other case the page leaves the focus where it is
- [ ] AC9: The line on the dish page in `docs/technical-design.md` says a failed load can be tried again on the page

## Out of scope

- Automatic retries, which milestone M6 plans
- A retry on the home page or in the footer
- A retry for a dish that does not exist, since asking again gives the same answer
- Changing the 10 seconds after which a request counts as failed
- Changing what the page does when its tab becomes visible again: it asks again by itself, keeps the error text on screen, and the button keeps reading "Try again"
- Visual design and design tokens, which milestone M5 decides
- A run with a real screen reader. The roles, the names, and the focus are checked instead, as in the earlier tasks of this page

## Areas of concern

None: no recorded decision conflicts with the request. The automatic retries M6 plans and a button a person presses can both exist.

## Open questions

## Questions asked

- What does the person see while the retry runs? → DEC-1
- What does the button read? → DEC-3
- Who asked, why now, and is there a deadline? The project owner asked, because the page tells people to try again and offers no way to. No deadline (source: the owner on 2026-12-30)
- Which failures can be tried again? The two failures to load, and not a missing dish, where "Try again" is wrong advice (source: `wiki/tasks/2026-12-23-dish-page/requirement.md`)
- Which language is the copy? English until M6 (source: `docs/roadmap.md`)
- Does the page retry by itself? No, M6 plans that (source: `docs/architecture/frontend.md`)
- A failure a retry can hardly fix, such as a missing API address or a spice level outside 0 to 3: it shows the button too. Accepted, since the page shows one text for all of them (source: the fresh reader, left as it is)

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [dish-page requirement](../2026-12-23-dish-page/requirement.md)
- [dish-back-home-link review](../2026-12-24-dish-back-home-link/review.md)
- [Glossary](../../GLOSSARY.md)
