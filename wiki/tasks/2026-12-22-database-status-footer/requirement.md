# database-status-footer

> [!SUCCESS] Agreed
> Created `2026-12-22` · Updated `2026-12-22` · Kind `feature`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"SL2 of wiki/specs/health-status.md" (slice SL2: Footer status line)

## What this actually means

Someone who opens the app cannot tell a database outage from a backend outage. Every page needs to say at its bottom, without sign-in, whether the database is reachable, is not reachable, or cannot be determined because the backend does not answer. It is needed now because the app is live and the backend part (SL1) is built.

```mermaid
flowchart TD
  A[Visitor opens any page] --> B["Đang kiểm tra…"]
  B --> C{Backend answers within 10 seconds, without an error?}
  C -->|no| D["Không liên lạc được máy chủ"]
  C -->|yes, database reachable| E["Cơ sở dữ liệu: hoạt động"]
  C -->|yes, database not reachable| F["Cơ sở dữ liệu: mất kết nối"]
  D --> G[Check again 60 seconds after the last check started, while the tab is visible]
  E --> G
  F --> G
  G --> C
```

## Affected users and systems

- App visitor: sees the status on every page
- Project owner: tells the two outages apart from the app
- Frontend: gains the footer status line
- Backend API: unchanged, and gets about one more public read per minute from each visible tab

## Constraints

- C1: The backend and its `databaseReachable` answer do not change
- C2: The four texts are exactly those of the spec: "Đang kiểm tra…", "Cơ sở dữ liệu: hoạt động", "Cơ sở dữ liệu: mất kết nối", "Không liên lạc được máy chủ"
- C3: While the tab is not hidden, focused or not, a check starts 60 seconds after the previous one started. Each check is one attempt with no retry, and the last result stays until the new one arrives
- C4: The footer meets WCAG 2.2 AA and is marked as Vietnamese
- C5: No new dependency, and no literal color, spacing, or other UI value
- C6: The existing page content and behavior do not change

## Acceptance criteria

- [ ] AC6: Every page, including the 404 page, shows without sign-in "Đang kiểm tra…" and then "Cơ sở dữ liệu: hoạt động" in the footer
- [ ] AC7: With the database stopped, the footer shows "Cơ sở dữ liệu: mất kết nối"
- [ ] AC8: With the backend stopped, slower than 10 seconds, or replying with an error, the footer shows "Không liên lạc được máy chủ", and the page shows and does what it would without the footer
- [ ] AC9: In an open, visible tab, the footer follows the database being stopped or started again within 70 seconds
- [ ] AC11: On return to a tab hidden for more than 60 seconds, a new check starts at once and its result, including "Không liên lạc được máy chủ", shows within 15 seconds without a reload
- [ ] AC12: A screen reader announces a changed status without interrupting, and stays silent when a check returns the same status

AC6 to AC9 keep the ids of the spec. AC10 is the backend log line of SL1, so its number is skipped. AC11 and AC12 are new here.

## Out of scope

- Any backend change
- A separate text for a backend that is waking up
- Styling beyond the browser default
- Translating the existing English page text
- The Feature-Sliced Design move (R2)
- A "check again" button
- Checks of OpenAI, Nominatim, or Supabase Auth
- History, alerts, or a status page
- Rate limiting

## Areas of concern

- K1: UI values must come from design tokens, which do not exist until M5 · Owner: project owner · Resolved: the footer ships unstyled and M5 styles it
- K2: The page is declared English but the footer is Vietnamese · Owner: project owner · Resolved: only the footer is marked Vietnamese
- K3: A sleeping Render backend shows as unreachable · Owner: project owner · Resolved: accepted, the next check corrects it

## Open questions

## Questions asked

- Who needs this and why? App visitors and the project owner, to tell a database outage from a backend outage (source: `wiki/specs/health-status.md`)
- What is done, and what is not included? AC6 to AC9 and Out of scope of the spec (source: the spec)
- Is there a deadline or constraint that changes the approach? No (source: the requirement of SL1)
- Is it acceptable that a sleeping Render backend shows "Không liên lạc được máy chủ" until the next check, and that an open tab may keep it awake? Yes, as the spec says
- What happens on return to a hidden tab? Check at once when the previous check started more than 60 seconds ago, otherwise wait for the cycle, as AC11
- Does a screen reader announce a change? Yes, politely, and it stays silent when the result is the same, as AC12
- Why now? Production already runs (`docs/deploy.md`), and SL1 built the backend part

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [health-status spec](../../specs/health-status.md)
- [Requirement of SL1](../2026-12-22-database-reachability-query/requirement.md)
