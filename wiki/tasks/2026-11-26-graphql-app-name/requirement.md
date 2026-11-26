# graphql-app-name

> [!SUCCESS] Agreed
> Created `2026-11-26` · Updated `2026-11-26` · Kind `feature` · Risk ``

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, set by `task-approve.sh`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /baozi-task picked, such as feature, fix, or refactor.
     /baozi-plan copies it into plan.md. -->

<!-- To pause this task, add a line here that starts with "On hold:" and gives
     the reason. task-list.sh then reports it as on-hold. Delete the line to
     resume. -->

<!-- A task that must wait for other task summaries has one line:
     Blocked by: <task-name>, <task-name>
     task-list.sh keeps it blocked until every named task has summary.md.
     Keep this as text when syncing to Plane. -->

<!-- A task started from a bug in Plane has a line here that starts with
     "Source:" and gives the identifier, such as AIPER-12. Write it as a line
     of its own with nothing after the identifier, because intake-check.sh
     finds the task by that whole line. -->

## What the client asked for
<!-- Their words, as literally as possible. Do not clean it up here. -->

Add an appName field to the GraphQL appInfo query on the backend, and show a line 'App name: <value>' on the frontend app info page.

## What this actually means
<!-- Your restatement after asking questions. This is the version that counts. -->

The `AppInfo` type gets a field `appName: String!`. Its value is the constant `APP_NAME = "AI Food Recommendation"` in `apps/backend/app/graphql/schema.py`, next to `APP_VERSION`. The home page requests `appName` in its existing `AppInfo` query and shows it in its own `<p>` element, `App name: AI Food Recommendation`, above the `Schema version: <value>` line.

## Acceptance criteria
<!-- Each one must be checkable by someone who did not write the code.
     "Works well" is not a criterion. "Export of 10k rows finishes under
     30s and opens in Excel 2016" is. Include at least one criterion on how
     the change fails, such as "a save the server refuses shows an error and
     never Saved", because the live step of /baozi-build drives a failure
     case for each feature. -->

- [ ] With the database running, the query `{ appInfo { appName } }` returns `{"data":{"appInfo":{"appName":"AI Food Recommendation"}}}`.
- [ ] With the database running, the query `{ appInfo { appName dbSchemaVersion } }` returns both fields.
- [ ] With the database stopped, any query that selects `appInfo`, including `{ appInfo { appName } }`, returns `data` null and error code `DATABASE_UNAVAILABLE`, as it does today.
- [ ] With a healthy backend, the home page shows two `<p>` elements in this order: `App name: AI Food Recommendation`, then `Schema version: <value>`.
- [ ] The query in `apps/frontend/src/graphql/app-info.graphql`, the query string in `apps/frontend/src/app/page.tsx`, and the generated `apps/frontend/src/gql/graphql.ts` all include `appName`.
- [ ] When the response has `appInfo` but no `appName`, or has `appName` but no `dbSchemaVersion`, the page shows `Something went wrong. Try again in a moment.` with `role="alert"`.
- [ ] The loading text and the database-unavailable message are unchanged.
- [ ] Backend tests cover the first three criteria, and frontend tests cover the fourth to sixth. The `APP_INFO_RESPONSE` fixture in `page.test.tsx` includes `appName`. The full suite passes.

## Out of scope
<!-- What the client might assume is included but is not.
     Write this down now, not during the argument later. -->

- Reading `appName` from the database or an environment variable.
- Changing the FastAPI title or the frontend metadata title.
- Making `dbSchemaVersion` independent of the database, so `appName` alone answers when the database is down.
- Updating `wiki/features/` and `wiki/operations/`. They stay correct and do not mention `appName`.
- Styling or translating the page.
- Handling an empty `appName`, because the constant always has a value.

## Open questions
<!-- Anything still unanswered. A task can be planned with open questions
     as long as they are visible. -->

None

## Questions asked
<!-- Each question /baozi-task asked before writing this, and the answer, one
     per line. requirement-gate.sh refuses an empty section, because a
     requirement nobody asked about is a guess. -->

- Q1, value and source of `appName`: a new backend constant `APP_NAME = "AI Food Recommendation"` in `schema.py`, type `str`, not null, not shared with the FastAPI title. Answer: yes, the recommended answer.
- Q2, `appName` when the database is down: keep the resolver as it is, so the whole `appInfo` fails. Answer: yes, the recommended answer.
- Q3, page layout: two `<p>` elements, App name above Schema version, and the generic error when either field is missing. Answer: yes, the recommended answer.
- Q4, scope, wiki, and deadline: the out-of-scope list above, no wiki change in this task, no deadline. Answer: yes, the recommended answer.
- The home page is the only page, so "the frontend app info page" is the home page. Source: `apps/frontend/src/app/page.tsx`.
- Codegen reads a live schema at `http://localhost:8000/graphql`, so `graphql.ts` is regenerated with the backend running. Source: `apps/frontend/codegen.ts`.

## Recorded rules checked
<!-- Each domain/ page read for this request, the rule in it that applies,
     and whether the request conflicts with it. Write `None:` and the reason
     when no page applies. requirement-gate.sh refuses an empty section. -->

None: `wiki/domain/` does not exist. `wiki/decisions/2026-11-03-use-graphql.md` (the whole API is GraphQL on Strawberry) was read and the request does not conflict with it.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
