# Plan for loading-status-ellipsis

> [!SUCCESS] Approved
> Created `2026-11-05` · Updated `2026-11-05` · Kind `fix` · Requirement `2642155559 1662`

## Options considered

### Option A: change the loading `<p>` in place

Render `<p role="status">Loading…</p>` at `apps/frontend/src/app/page.tsx:47`. One element changes, and it matches how the error state already marks itself with `role="alert"` on a `<p>`.

### Option B: a shared loading component

Move the loading text into its own component with the role. The page has one loading state and no other caller, so the component would have one user.

### Recommendation

Option A, because the page has a single loading element and the error state already sets its role on the `<p>` in the same way.

## Breakdown

1. Change the pending test in `apps/frontend/src/app/page.test.tsx:133-139` to expect `getByRole("status")` with the text `Loading…`, rename it to match, and watch it fail.
2. Change `<p>Loading...</p>` to `<p role="status">Loading…</p>` in `apps/frontend/src/app/page.tsx`, and update the `getByText("Loading...")` assertion at `apps/frontend/src/app/page.test.tsx:122` to `Loading…`. Watch the whole file pass.

## Files to touch

<!-- scope:begin -->
- apps/frontend/src/app/page.tsx
- apps/frontend/src/app/page.test.tsx
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/app/page.tsx:50-52`: a `<p>` that carries its ARIA role directly, `role="alert"` for the error state.
- `apps/frontend/src/app/page.test.tsx:127`: an assertion that finds an element by role and checks its text with `toHaveTextContent`.
- `apps/frontend/src/app/page.test.tsx:133-139`: the pending test setup with a `fetch` that never resolves.

## Blast radius

None: a search of `apps/` outside `node_modules` and `.next` finds the text `Loading...` only in `page.tsx:47` and in `page.test.tsx:122`, `:133`, and `:138`, all inside the scope. No other element on the page has `role="status"`, so `getByRole("status")` matches one element.

## Answered up front

- Unused code: keep
- Tests: `docker compose exec frontend npm test`
- Base: `bc13c83`, the head of `main`, where `fix/loading-status-ellipsis` starts. The work stays on `fix/loading-status-ellipsis` and nothing is committed on `main`, which the user confirmed.
- Questions the build may raise: None: the change is the text and role of one element and the tests that read it.

## Test seams

- The page rendered with Testing Library and a pending `fetch`. It catches a wrong text, a three-dot text, or a missing `role="status"`. It misses how a real screen reader announces the text.
- The timeout test at `apps/frontend/src/app/page.test.tsx:122`, which reads the loading text before the request times out. It catches a loading text that differs between the two tests.

## Risks

The working tree holds uncommitted changes of the user's in `knowledge-base/README.md` and `knowledge-base/tasks/README.md`. This plan touches neither.

## Rollback

Revert the commit. The page goes back to the plain `<p>Loading...</p>`.
