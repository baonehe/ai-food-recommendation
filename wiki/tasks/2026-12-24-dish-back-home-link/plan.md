# Plan for dish-back-home-link

> [!SUCCESS] Approved
> Created `2026-12-24` · Updated `2026-12-24` · Kind `feature` · Risk `low` · Requirement `1471703435 6473` · Approved by `trusted`

<!-- `baozi task-advance` writes the status line from state.yml, Approved once
     the user approves the plan. Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity · design-parity ·
     upgrade · migration · observability.
     Requirement: the checksum of the requirement this plan answers, which
     `baozi task-advance` writes when the plan is approved. Once requirement.md
     changes, plan-gate.sh refuses the plan until /baozi-plan plans it again.
     Approved by: absent unless /baozi-task approved the plan without asking.
     `baozi task-advance … --by trusted` writes `trusted` for a trivial or small
     plan at the trusted level. plan-gate.sh refuses `trusted` unless
     autonomy-level.sh and task-size.sh agree. -->

## Agreed scope

## Options considered

### Option A: `link inside the page`

The page renders one `Link` of `next/link` to `/`, in a paragraph of its own before the content of whichever state it is in. It costs a change to `expectOnlyAlert`, the helper that today requires the alert text to be the only text on the page, and the page's four separate returns gain one shared piece of markup.

### Option B: `link in a layout of the dish route`

A new `apps/frontend/src/app/dishes/[id]/layout.tsx` renders the link above its children, and the page and its tests stay untouched. It costs a new file outside the two the client named, a test file of its own because the page test never renders a layout, and a link that no test of the page's states can see.

### Recommendation

Option A, because C2 limits the change to the dish page and its test, and Option B needs two files outside them.

## Breakdown

The data shape does not change. The page keeps its one `State` with the statuses `loading`, `value`, `notFound`, and `error`, and the link depends on none of them. The page renders it once, before the content its state selects.

1. Show the link with the dish. In the `value` state, render a `Link` of `next/link` with `href="/"` and the text "Back to home", in a paragraph before the heading. The test renders an existing dish and expects exactly one element of role `link`, named "Back to home", with the attribute `href` equal to `/`, beside the heading and the spice level line. The item ends with a run in the browser against the local stack: open `/dishes/<id>` of a dish in the local database, follow the link, and the home page shows at the address `/` (AC1, AC2)
2. Show the link in every other state. Move the link out of the `value` return, so the page renders it before the content of every state. One test expects the single link while the request is pending, with a status whose whole text is "Loading…". `expectOnlyAlert` changes to expect the single link, an alert whose whole text is the given text, and a page whose whole text is "Back to home" followed by that text, so every missing-dish and failure case that calls it checks the link and still rejects a raw error text, a dish name, or a spice level (AC3, AC4)

## Proof

- AC1 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows one Back to home link to the home page beside the dish`
- AC2 → a run in the browser against the local stack: `/dishes/<id>`, follow "Back to home", and the home page shows at `/`. The `href` check of the AC1 test backs it
- AC3 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the Back to home link outside the status while the request is pending`
- AC4 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the missing-dish text when no dish has the id`, with `::shows the missing-dish text when the API refuses the id`, `::shows an alert and no dish when the request fails with %s`, `::shows the generic text when no answer comes back for an invalid id`, and `::shows an alert and no dish when the reply holds %s`

## Constraints met

- C1 → no file under `apps/backend/` is in scope, and the page sends the same query (item 1)
- C2 → Files to touch holds the page and its test alone (item 1)
- C3 → the task's branch starts at the head of `dev`, `454fdd9` (item 1)
- C4 → `next/link` is part of `next`, which `apps/frontend/package.json` already holds (item 1)
- C5 → the link sits outside the status and the alert, and the tests require the whole text of each to be the text of today (item 2)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/frontend/src/app/dishes/[id]/page.tsx`: renders the link in every state
- `apps/frontend/src/app/dishes/[id]/page.test.tsx`: the link tests, and `expectOnlyAlert` allows the link
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/app/dishes/[id]/page.tsx:53-67`: the four returns, one per state, that the link goes before
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:49-62`: `renderPage` and `expectOnlyAlert`, the helper item 2 changes
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:87-90`: a role query with an attribute check, for the link's `href`
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:94-100`: the pending request, for the loading case
- `apps/frontend/eslint.config.mjs:6-7`: the presets that run `@next/next/no-html-link-for-pages` as an error, so a plain `<a href="/">` fails lint

No file of the frontend renders a link or imports `next/link` or `next/navigation` today, and no test mocks either. `apps/frontend/vitest.config.ts` sets no Next.js alias, so in a test `next/link` resolves to `next/dist/client/link.js` of next 16.4.4, which renders an `<a href>` with no router mounted and does not throw, read in the source and not yet run.

## Blast radius

None: the change adds markup to a page whose only export is its default component, which no file imports but its test. No shared function, type, wire format, or config default changes, and `apps/frontend/src/app/layout.tsx` wraps the page as before.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Base: `dev`

## Test seams

- The rendered page with `fetch` stubbed: catches a missing or second link, a wrong name or `href`, a link inside the status or the alert, and any extra text in a failure state. Misses the navigation itself, and the App Router build of `Link`, because Vitest loads the Pages Router build
- A run in the browser against the local stack: catches a link that does not open the home page. Misses nothing the criteria name, and runs once, by hand

## Risks

- Riskiest: item 1, the first use of `next/link` in this frontend. In a test, `Link` finds no `IntersectionObserver` and sets state from an idle callback after mount, which can warn about an update outside `act` or run after `cleanup`. If it does, the test file stubs `IntersectionObserver`, and a mock of `next/link` is the last resort because it would hide the real `href`
- The exact text check of `expectOnlyAlert` fixes the link's place before the content. A later task that moves the link changes that helper
- In production, `Link` prefetches the home route when the link is in view, one extra request per visit of a dish page
- The route table of `docs/technical-design.md` does not mention the link (K1)
- The link's text stays in English until M6 translates the page (K2)
- R2 moves this page with its link into a page slice, with no change in behavior
- Risk is `low` because the change is isolated to one page and a revert undoes it

## Rollback

Two-way. Revert the pull request: no data, schema, or API changes, and no other page depends on the link.

## Related

- [Requirement](requirement.md)
- [dish-page plan](../2026-12-23-dish-page/plan.md)
- [Structure the frontend with Feature-Sliced Design](../../decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
