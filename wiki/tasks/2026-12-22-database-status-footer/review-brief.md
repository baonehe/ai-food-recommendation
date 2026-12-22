# Review brief of database-status-footer

> [!NOTE] Draft
> Created `2026-12-22` · Updated `2026-12-22` · Round `2`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

Every page now ends with a Vietnamese status line that says whether the database is reachable, is not reachable, or cannot be determined because the backend does not answer properly.

```mermaid
flowchart TD
  L["RootLayout: page, then DatabaseStatusFooter, inside Providers"] --> S["Show 'Đang kiểm tra…'"]
  S --> Q["useQuery: one request for databaseReachable, 10 s timeout"]
  Q --> A{"Answer holds a boolean and no error?"}
  A -->|no| U["'Không liên lạc được máy chủ'"]
  A -->|true| UP["'Cơ sở dữ liệu: hoạt động'"]
  A -->|false| DOWN["'Cơ sở dữ liệu: mất kết nối'"]
  U --> W["Next check 60 s after this one started, held while the tab is hidden"]
  UP --> W
  DOWN --> W
  W --> Q
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Has anyone seen the footer in a real browser? → Not yet · `test-report.md` records no live drive or browser check, and no test renders the 404 page.
- (!) Can this go to `main` before the backend part? → No · `databaseReachable` is on `dev` and not on `main`, so until Render serves it every visitor reads "Không liên lạc được máy chủ".
- (!) Can the footer report trouble when the database is fine? → Yes, briefly · a sleeping Render backend that takes more than 10 seconds shows as unreachable until a later check succeeds.
- Can an error message from the server reach the visitor? → No · the footer renders only one of the four fixed texts in `TEXTS`.
- Can a failing check break the page? → No · the footer sits beside the page with its own query key, `request` returns a code instead of throwing, and `layout.test.tsx` renders the page next to a failing footer.
- Will open tabs flood the backend? → No retries · each visible tab starts about one check a minute, a hidden tab starts none, and the backend runs at most 4 database checks at once per event loop.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Polling with an interval worked out from the last check

Polling means asking the server again on a timer. A data-fetching library such as TanStack Query restarts its timer when an answer arrives, so a fixed 60 second interval would put checks 60 seconds apart plus the time each one takes.

`checkDatabase` measures `tookMs`, and `untilNextCheck` returns 60 000 ms minus it, held between 1 000 and 60 000 ms. The same function sets `refetchInterval` and `staleTime`, so a return to a hidden tab checks at once only when a check is due. `retry: false` and `networkMode: "always"` give one attempt, also when the browser is offline.

### Polite live region

A live region is a part of a page that a screen reader reads out when its text changes, without the user moving to it. A polite one waits until the reader finishes what it is saying.

The footer text sits in `<p role="status">` inside `<footer lang="vi">`. A check that returns the same status leaves the text unchanged, and a test watches the region through three more checks and sees no DOM change.

### Failures returned as values

Instead of throwing, a request function can return either the data or an error code, and the caller checks which one it got.

`request` returns `{ data }` or `{ code }`, and `toStatus` turns any code, and any `databaseReachable` that is not a boolean, into "unreachable". So a failed check replaces the last good answer on screen and does not hide behind it.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

A visitor can now tell a database outage from a backend outage without signing in.

```mermaid
flowchart LR
  subgraph Before
    B1["Visitor opens a page"] --> B2["Page content only"]
    B2 --> B3["No status line that follows the database"]
  end
  subgraph After
    A1["Visitor opens a page"] --> A2["Page content and status footer"]
    A2 --> A3["Database working or disconnected"]
    A2 --> A4["Server unreachable"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- Each visible tab adds about one public read a minute that reaches the database, and rate limiting is out of scope.
- An open tab may keep the free Render backend awake.
- A sleeping Render backend reads as unreachable until a later check succeeds.
- When the computer sleeps or the tab freezes during a check, the check on return waits for it, so the new status can take about 21 seconds instead of 15, with a false "Không liên lạc được máy chủ" first.
- No log records "Không liên lạc được máy chủ", since only the browser knows it.
- The footer has no style until M5.
- Only the footer is marked Vietnamese, while the page stays declared English.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-22: TanStack Query with a computed interval, instead of a hand-written hook with `setTimeout` and `visibilitychange`, which would rewrite timer and visibility handling the library already has.
- 2026-12-22: The user accepted the slower return after a sleep or freeze during a check as rare and self-correcting.
- 2026-12-22: The footer keeps the result-object style, because with a thrown error a failed refetch would keep the last good answer on screen and hide an outage.
- 2026-12-22: The footer is planned to move to `src/widgets/database-status/` in the R2 restructuring, because routes may import widgets and not features.
- 2026-12-22: Sharing a test helper with `page.test.tsx` and moving `retry` and `networkMode` to the `QueryClient` defaults were skipped, to stay inside the file scope and leave the page's offline behavior as it is.
- Round 1: The tests for a held check and for a clock set back now answer with a real successful response, where they had run the network error path.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A small status that many visitors may read a minute late suits polling, with no open connection to manage.
- **Where it stops.** When a change must show within seconds, or many tabs make the reads costly, a server push or a cached status fits better.
- **To practise.** Set `refetchInterval` to a plain 60 000, make each check take 8 seconds in a test with fake timers, and watch the start times drift.

Keywords: `polling` · `refetchInterval` · `staleTime` · `live region` · `fake timers`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
