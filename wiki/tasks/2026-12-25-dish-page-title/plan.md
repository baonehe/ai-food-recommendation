# Plan for dish-page-title

> [!SUCCESS] Approved
> Created `2026-12-25` · Updated `2026-12-25` · Kind `feature` · Risk `low` · Requirement `2007535763 5120`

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

The user answered "yes" on 2026-12-25 to: "Đồng ý, dùng đúng 4 file này và thêm bước kiểm tra Forward."

- Files, none of them new: `apps/frontend/src/app/dishes/[id]/page.tsx`, `apps/frontend/src/app/dishes/[id]/page.test.tsx`, `docs/technical-design.md`, `tests/test_ci_workflow.py`
- In scope: "Khi trang hiện món, tab ghi "Phở bò · baozi-food". Các trạng thái khác và trang chủ ghi "baozi-food"."
- In scope: "Kiểm tra thêm trên trình duyệt thật: mở món, bấm "Back to home", rồi bấm Forward."
- Out of scope: "Backend, `layout.tsx`, tiêu đề riêng cho trang khác", "Tên món trong HTML do server gửi", "Rút gọn tên dài, phân biệt hai món trùng tên"

## Options considered

### Option A: the dish state renders the title

The page already holds one state out of four: loading, value, notFound, or error. Only the value state has a name, and it gains a `<title>` element beside its heading, with the text "<name> · baozi-food".

React 19 moves a rendered `<title>` into the head, in front of the one the root layout sets, and removes it when the value state stops rendering. The title then follows what the page shows with no new state, effect, or flag.

Cost: while a dish is shown the head holds two titles, and the browser reads the first. React puts the title mounted last in front, so the dish's title wins only when it mounts after the one of Next.js. Item 1 proves this against a title already in the head, and only the live check can prove it under Next.js.

### Option B: an effect writes `document.title`

An effect sets `document.title` when the state is value, and its cleanup writes "baozi-food" back.

Cost: the page must name the product's title a second time and restore it on every path out of the value state. A missed path leaves the name of a dish on a tab that shows none, which AC2 forbids. The effect also writes into a node that Next.js owns, and it does not remove the ordering cost of option A: a title Next.js mounts after the effect ran still stands in front.

### Recommendation

Option A, because the title is rendered from the same state as the heading, so a tab cannot name a dish the page does not show.

## Breakdown

1. The tab title follows the dish the page shows (AC1, AC2, AC3, AC4). Tests in `page.test.tsx`, with a head that holds `<title>baozi-food</title>` as the root layout provides. Code: the value state of `page.tsx` renders the title as one string.
   - Fails first: a shown dish gives "Phở bò · baozi-food", and two dishes with different names give two titles that each start with their own name.
   - Guards in this item, which pass before the change: the title reads "baozi-food" while loading, for each error text, for a dish that does not exist, while the page asks again after a failure, while the mounted page changes from a shown dish to another id that is still loading, and after the page is left.
   - Also fails first: a dish shown again from the cache, with no new request, gives its title at once, and a name that holds HTML is in the title as text.
   - The existing tests on the exact text of the page keep C4.
   - Order: write the test of a shown dish and see it fail, render the title, then run the live check. Write the other tests only once it passes, because none of them can show a wrong order under Next.js.
   - Live check: open a dish by its address, follow "Back to home", then press the browser's Forward button. The three titles are "<name> · baozi-food", "baozi-food", and "<name> · baozi-food". Run it on `next dev` and on a production build.
2. The route table says the dish page titles the tab (AC5). Test: `test_the_documents_hold_the_dish_page` asserts that the `/dishes/[id]` row says the browser tab is titled with the dish's name, and keeps its `name.*spice level` assertion. Text: the row of `docs/technical-design.md`.

## Proof

- AC1 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::titles the tab with the dish's name and the product's name`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::titles the tab at once for a dish already in the cache`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::titles the tab with a dish name that holds HTML as text`, and the live drives `dish page, an existing dish` and `dish page, Back to home then Forward`
- AC2 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::keeps the title baozi-food while the page shows no dish`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::keeps the title baozi-food while it asks again after a failure`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::drops the name of the dish shown before while another dish loads`, and the live drive `dish page, a dish that does not exist`
- AC3 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::gives two dishes two titles that start with their own names`, and the live drive `dish page, an existing dish`, which opens two dishes in two tabs
- AC4 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::gives the title back when the page is left`, and the live drive `dish page, Back to home`
- AC5 → `tests/test_ci_workflow.py::DishPageDocsTest::test_the_documents_hold_the_dish_page`

## Constraints met

- C1 → no file under `apps/backend/` is in the file list, and the query already returns the name (item 1)
- C2 → the title is a plain element that React moves into the head. The tests run the installed React 19.3.1, and the browser runs the canary build of 19.3.0 that Next.js 16.4.4 bundles. Both place it the same way (item 1)
- C3 → the title and the heading read the same `name` of the value state, and the product's name is written "baozi-food" (item 1)
- C4 → the title renders in the head, and the existing tests on the exact text of the body stay unchanged and green (item 1)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/frontend/src/app/dishes/[id]/page.tsx`: the value state renders the title
- `apps/frontend/src/app/dishes/[id]/page.test.tsx`: the tests of the title in every state
- `docs/technical-design.md`: the route table row names the tab title
- `tests/test_ci_workflow.py`: the assertion on that row
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/app/dishes/[id]/page.tsx:11-15`: the state type the title derives from, which stays as it is
- `apps/frontend/src/app/dishes/[id]/page.tsx:44-60`: the component that renders each state, where the value state gains the title
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:27-58`: the fake replies and the `renderPage` helper to reuse
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:236-250`: the test of asking again after a failure, to copy for the title
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:78`: the `cleanup()` call, beside which the tests reset the head
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:269-282`: the test of a dish shown again from the cache, to copy for the title
- `tests/test_ci_workflow.py:142-150`: the assertion on the route table row, whose helper needs exactly one matching line
- `docs/technical-design.md:271`: the row to extend
- `wiki/tasks/2026-12-23-dish-page/live/drive.mjs`: the earlier live drive of this page. It only opens addresses, so the new drive adds the click on "Back to home" and the Forward button
- `apps/frontend/src/app/layout.tsx:7-9`: the title every page has today, which stays unchanged

## Blast radius

None: the page exports nothing another file imports, and the root layout, its metadata, and the home page are not in the file list. No code or test in `apps/frontend/src` reads the document's title.

One dependent outside our code changes its behavior. The route announcer of Next.js speaks the title to screen readers when it differs from the title at the navigation before. Every title is the same today, so it stays silent. After this change it speaks the dish's title when a person goes Forward to a dish.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`, and `python3 tests/test_ci_workflow.py` for the documents
- Base: `dev`
- Questions the build may raise: six, each with its answer below
  - Where does "baozi-food" in the title come from? A literal in `page.tsx`. No shared constant exists, and the root layout that holds the other literal is outside the file list.
  - React warns when a `<title>` has more than one child. Build the text as one string.
  - The tests render the page without the root layout. Put `<title>baozi-food</title>` in the head before each test and remove it after, so "baozi-food" is what the document reads when the page renders no title. Remove it after `cleanup()`, which unmounts the page first.
  - `renderPage` cannot change the id of a mounted page. The test of another dish renders the page itself and rerenders it with new `params` under the same `QueryClient`.
  - Where does the production build run? In a copy of `apps/frontend` outside the repo, with `next build` and `next start`, because the running container shares `.next` with the repo. The backend allows one origin only, so the copy calls a small fake API. If the build cannot run there, `test-report.md` says production is unchecked.
  - What if a live title is wrong? The build stops and the task returns to `/baozi-plan`. It does not switch to option B, which has the same ordering cost.

## Test seams

- The page component in jsdom with a faked `fetch`: catches the title in every state and when the page is left. It misses how the title of Next.js and the rendered one are ordered in a real head.
- The live drive in a browser, against the running containers and against a production build: catches that order, the title after "Back to home", and the title after Forward, when the dish comes from the cache.
- The documents test: catches a route table row without the tab title.

## Risks

- Riskiest: item 1, because the approach depends on the rendered title standing in front of the title Next.js writes, and only the live check can show that under Next.js 16.4.4
- Not proven yet: after Forward the dish renders from the cache at once, while Next.js mounts its head again and may finish later. Its title would then stand in front, and the tab of a shown dish would read "baozi-food"
- No probe ran, so the order after Forward rests on reading the code of Next.js and React. The live check of item 1 settles it before the other tests are written
- The running containers serve `next dev`, and people get a production build on Vercel, whose tree around the head differs. A check on `next dev` alone does not prove AC1 and AC4 for them
- No page links to a dish today. A later link to a dish already in the cache mounts the page and the head of Next.js together, so the task that adds the link checks the title again
- The dish's title is absent from the HTML the server sends, so it appears a moment after the page loads (K1)
- Risk `low`: one page changes, nothing imports it, and a revert undoes it

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Related

- [The requirement](requirement.md)
- [dish-page plan](../2026-12-23-dish-page/plan.md)
