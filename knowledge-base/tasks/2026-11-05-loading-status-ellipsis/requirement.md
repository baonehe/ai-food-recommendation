# loading-status-ellipsis

> [!SUCCESS] Agreed
> Created `2026-11-05` · Updated `2026-11-05` · Kind `fix`

## What the client asked for

Quick fix: trên trang chủ, chữ loading đang là "Loading..." với ba dấu chấm và là một thẻ <p> trơn. Đổi nó thành "Loading…" (ký tự ellipsis) và thêm role="status" để screen reader đọc được. Làm ở checkout hiện tại.

## What this actually means

While the app info query is pending, the home page in `apps/frontend/src/app/page.tsx` renders a plain `<p>Loading...</p>` with three full stops. It renders `<p role="status">Loading…</p>` instead, with the single ellipsis character U+2026, so a screen reader announces it as a live status.

## Acceptance criteria

- [ ] While the request is pending, the home page shows the text `Loading…` with the U+2026 character, and no element shows `Loading...`.
- [ ] That element has `role="status"`, and `getByRole("status")` finds it with the text `Loading…`.
- [ ] The error state keeps `role="alert"` and the value state renders as before, and the tests in `apps/frontend/src/app/page.test.tsx` pass.

## Out of scope

- The error and value states of the page.
- Any other page, component, or loading indicator.
- The backend and the GraphQL schema.

## Open questions

None.

## Questions asked

- Q1: Which flow and checkout? Answer: preset `quick-fix` on the main checkout, branch `fix/loading-status-ellipsis`, with no commit on `main`, and a minimal requirement and plan written by the assistant.

## Recorded rules checked

None: the request changes the text and role of one element and touches no page under `knowledge-base/domain/`.
