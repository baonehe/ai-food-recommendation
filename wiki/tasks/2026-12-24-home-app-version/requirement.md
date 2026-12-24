# home-app-version

> [!SUCCESS] Agreed
> Created `2026-12-24` · Updated `2026-12-24` · Kind `feature`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"feature: the home page shows the app version from the appVersion query, next to the schema version. The base branch is dev. Keep it as small as possible. Do not start a builder tab."

## What this actually means

Someone who opens the home page can see which version of the app the backend runs, together with the database schema version it already shows, without sending a query by hand.

```mermaid
flowchart TD
  A[Person opens the home page] --> B[Loading… is shown]
  B --> C{Did a full answer come back?}
  C -->|yes| D[Schema version, and App version directly below it]
  C -->|database unavailable| E[The database is unavailable]
  C -->|any other failure, or a version is missing| F[Something went wrong]
```

## Affected users and systems

- Anyone who opens the home page, mostly the project owner after a deploy
- Frontend: the home page only
- Backend and database: unchanged

## Constraints

- C1: Opening the home page sends no more requests than today, counting the footer's
- C2: The backend and its schema do not change
- C3: The work starts from `dev` and merges into it
- C4: The build runs in the current session, with no builder tab
- C5: The change holds only what the acceptance criteria need: no new dependency, component, or refactor

## Acceptance criteria

- [ ] AC1: When the backend answers, the home page shows `App version: <version>` on its own line directly below `Schema version: <version>`, and the value equals what `{ appVersion }` returns, `0.1.0` today
- [ ] AC2: When the version query fails, including when the database is unavailable or the API address is not set, or its answer lacks either version, the page shows the same alert text it shows today for that failure, and neither version
- [ ] AC3: While the version query is pending, the page shows `Loading…` and neither version

## Out of scope

- Showing the app version while the database is down
- Refreshing the version in a tab that stays open. A reload shows the new one, as for the schema version today
- The frontend's own version, a commit hash, or a build date
- The status footer, and any styling
- Vietnamese copy

## Areas of concern

- K1: The backend can answer the app version with the database down, but the page then shows only the alert · Owner: project owner · Resolved: accepted, since showing it takes a second request, which C1 rules out

## Open questions

## Questions asked

- Where does the value come from? The `appVersion` query. Source: the request
- Which branch does the work start from? `dev`. Source: the request
- How large may the change be? As small as possible. Source: the request
- Where does the build run? In this session, with no builder tab. Source: the request, repeated with the yes
- Q1: When the database does not answer, should the page still show the app version? No, only the alert, as today
- Q2: Where does the version go, and in which words? On its own line, `App version: 0.1.0`, directly below `Schema version: 1`, in English like the rest of the page
- Q3: Who asked, and why now? The project owner, to check the version after each deploy. No incident prompted it
- Q4: Is there a deadline? No

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [The structure of the frontend](../../decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md)
- [Commands](../../operations/commands.md)
