# Review brief of graphql-app-name

> [!NOTE] Draft
> Created `2026-11-26` · Updated `2026-11-26` · Round `1`

<!-- baozi-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

The backend gains a top-level GraphQL field `appName` that returns the constant "AI Food Recommendation", and the home page asks for it in its `AppInfo` request and shows "App name: <value>" directly above the schema version.

```mermaid
flowchart TD
    page["page.tsx sends query AppInfo { appInfo { dbSchemaVersion } appName }"] --> backend["schema.py Query"]
    backend --> appInfo["app_info reads the database"]
    backend --> appName["app_name returns APP_NAME, no database"]
    appInfo --> result["postQuery result"]
    appName --> result
    result --> decide{"toState: error code, or dbSchemaVersion or appName null?"}
    decide -->|yes| alert["p role=alert with the message for the code"]
    decide -->|no| lines["p App name, then p Schema version"]
```

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### GraphQL null propagation

In GraphQL, a field declared non-null that fails turns its parent into null. When the parent is also non-null, the null moves up until it reaches a nullable parent, which for a top-level field is the whole `data` object.

`appInfo` is non-null, so a database error in `app_info` empties `data` and the response carries only `DATABASE_UNAVAILABLE`. That is why the page cannot show the name during an outage even though `app_name` never touches the database. The backend test `test_app_name_returns_when_the_database_refuses_connections` checks the field alone, where it does answer.

### Generated operation types

GraphQL Code Generator reads the schema and the `.graphql` documents and writes a TypeScript type for each operation, so the code that reads a response is checked against the schema.

`app-info.graphql` gains `appName`, and `npm run codegen` writes `appName: string` into `Query` and `AppInfoQuery` in `graphql.ts`. A test compares the query string in `page.tsx` with `app-info.graphql`, and the CI step `Codegen drift` regenerates `graphql.ts` and fails on any difference.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

A visitor to the home page now sees the app name above the schema version, and sees neither line when the request fails or the response lacks `appName`.

```mermaid
flowchart TD
    subgraph Before
        b1["Home page loads"] --> b2["Schema version: 1"]
    end
    subgraph After
        a1["Home page loads"] --> a2["App name: AI Food Recommendation"]
        a2 --> a3["Schema version: 1"]
    end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- The name and the schema version share one request, so a database outage hides the name too, although `appName` resolves without the database. The requirement puts showing the name on failure out of scope.
- The page treats a missing `appName` as an error, so a frontend that reaches an older backend loses the schema version line as well and shows "Something went wrong".
- The name is a constant in `schema.py`, separate from the FastAPI title "AI Food Recommendation API", so renaming the app means editing both.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-11-26: `appName` is a top-level Query field (Option A) instead of a field inside `AppInfo`, so it answers with the database down.
- 2026-11-26: the two `<p>` elements are returned in a fragment, so they stay direct siblings and the layout does not change.
- 2026-11-26: only a null or missing `appName` is an error. An empty string renders "App name: ".
- 2026-11-26: the test step ran the two changed test files, one command per half, because the scoped test command joined both halves into a line that does not run.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A top-level field with no dependencies is the simplest way to add a value that must survive a failure in another resolver.
- **Where it stops.** Asking for that field in the same request as a non-null field that can fail gives up the independence, because the null propagates to `data`.
- **To practise.** Make `appInfo` nullable in a scratch branch and watch the response keep `appName` while `appInfo` is null during an outage.

Keywords: `GraphQL null propagation` · `graphql-codegen` · `TanStack Query`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Review](review.md)
- [Plan](plan.md)
