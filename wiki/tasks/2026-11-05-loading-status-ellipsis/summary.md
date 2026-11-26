# Summary of 2026-11-05-loading-status-ellipsis

> [!NOTE] Draft
> Created `2026-11-05` · Updated `2026-11-05`

<!-- Status: Draft until the PR is merged · Merged once it is. Set Updated
     whenever this file changes. -->

## What changed

The pending state of the home page now renders `<p role="status">Loading…</p>`, with the single ellipsis character U+2026 and a `status` role, in place of `<p>Loading...</p>`. The role follows the `role="alert"` that the error state already sets on its `<p>`, so no new component is added. Read `apps/frontend/src/app/page.tsx:47` and the two loading tests in `apps/frontend/src/app/page.test.tsx`.

```diff
-    return <p>Loading...</p>;
+    return <p role="status">Loading…</p>;
```

## Why

While the app info query is pending, the home page showed a plain paragraph with three full stops that a screen reader did not announce as a status. Left as is, a screen reader user gets no cue that the page is waiting.

## Acceptance criteria

- [x] While the request is pending, the home page shows the text `Loading…` with the U+2026 character, and no element shows `Loading...`. · Evidence: test `shows a generic message when the backend accepts the request and never answers` finds `Loading…`, and `grep -rn "Loading\.\.\." apps/frontend/src` prints nothing
- [x] That element has `role="status"`, and `getByRole("status")` finds it with the text `Loading…`. · Evidence: test `announces Loading… as a status while the request is pending` in `apps/frontend/src/app/page.test.tsx`
- [x] The error state keeps `role="alert"` and the value state renders as before, and the tests in `apps/frontend/src/app/page.test.tsx` pass. · Evidence: `docker compose exec -T frontend npm test` printed 14 passed, 0 failed, and the diff leaves the error and value branches of `page.tsx` untouched

## Tests

Recorded command from `operations/commands.md`: `docker compose exec -T backend uv run pytest` printed 13 passed. It covers the backend only and does not reach `page.tsx`.

Frontend command from the approved plan: `docker compose exec -T frontend npm test` printed 14 passed, 0 failed, in 1 file. `docker compose exec -T frontend npx tsc --noEmit` exited 0 with no output.

Not tested: lint, because `operations/commands.md` records none and no linter is configured. The production build was not run. The page was not loaded in a real browser or with a screen reader, so how a screen reader announces the text is unchecked.

## Evidence

Base run: Failed 2. The changed `page.test.tsx` ran on base commit `bc13c83` in a one-off `node:22-bookworm-slim` container with `npm ci && npm test`. Both failures read the old `<p>Loading...</p>`:

- `shows a generic message when the backend accepts the request and never answers`: no element with the text `Loading…`.
- `announces Loading… as a status while the request is pending`: no element with the role `status`.

The other 12 tests passed on the base.

## Merge danger

None: a search of `apps/` outside `node_modules` and `.next` finds the text `Loading...` only in `page.tsx:47` and in `page.test.tsx:122`, `:133`, and `:138`, all inside the scope. No other element on the page has `role="status"`, so `getByRole("status")` matches one element.

## Handover checklist

- [x] Acceptance criteria · Evidence: the three criteria above, each with a test or command
- [ ] Lint, type check, tests, build · Not verified: type check and tests pass (`tsc --noEmit` exit 0, 14 frontend and 13 backend tests passed). No lint command exists, and the build was not run
- [x] Architecture, design system, API contract · Evidence: `review.md` has no open 🔴 finding
- [x] Tests for new behavior · Evidence: the `status` role test fails on base commit `bc13c83` and passes on the branch
- [x] Secrets · Evidence: `git diff --stat bc13c83` shows no `.env` file, and the two task paths hold no key
- [x] Documentation · Evidence: the change touches no README, API doc, or ADR

## Decisions made without asking

- Committed the failing test (`63d7a13`) before the fix, as the `fix` playbook says. Only `apps/frontend/src/app/page.test.tsx` was staged, so the user's uncommitted `knowledge-base/README.md` and `knowledge-base/tasks/README.md` stay untouched. Undo with `git reset --soft HEAD~1` before any later commit.

## Knowledge base updates

Deferred to `/b-knowledge`. Two gaps, both found while running the tests:

1. `operations/commands.md`, section "The command for the full suite, and for a single file or test". The text says "None yet. No test exists" and records only the backend command. Proposed patch: replace that sentence with "Pytest, Vitest, and Testing Library tests exist." and add the line `frontend full suite: docker compose exec frontend npm test`.
2. `TESTING.md`, section "What is tested, and at what level". The first sentence says "No test exists yet", while 13 backend and 14 frontend tests run. Proposed patch: replace it with "Backend and frontend tests exist. The levels below are the plan in Step 6 of `AI-Food-Recommendation-Engineering-Playbook.md`." Which levels exist today is for the user to confirm.

`kb-pointer-check.sh` printed no broken pointer.

## Rollback

Two-way. Revert the commit. The page goes back to the plain `<p>Loading...</p>`.

## Deployment

None.

## Open items

- Test Result: `review.md` 🟡 (accessibility) `apps/frontend/src/app/page.tsx:47`: nobody loaded the page in a real browser or screen reader, so whether the status is announced is unverified. A live region that appears with its text already inside may not be announced.
- Test Result: Handover row "Lint, type check, tests, build" is Not verified for lint and build. No lint command is recorded, and the build was not run.
- Test Result: `test-report.md` records `Reached: code only` for the browser check. The `mcp__chrome-devtools__*` tools were not connected.
