# Review of 2026-11-03-frontend-typed-query

> [!SUCCESS] Cleared
> Created `2026-11-05` · Updated `2026-11-05` · Skills `accessibility · api · comments · convention · correctness · design · performance · requirement · security` · Reviewer `bao-reviewer` · Round `3` · Commit `d0fb8a795143057f96d0b839883e996d9e2dbc7a`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, bao-reviewer when
     /b-review dispatched it. Only a task:n-a review says none.
     Round counts the /b-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran, the point the next round diffs from. -->

## 🔴 Blocking
<!-- Must be fixed before /b-ship. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security) file:line: finding`. Tick to
     `- [x] (security) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     skill that raised the finding, and /b-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

- [x] (performance) apps/frontend/src/lib/graphql-client.ts:18: the page's only request, `fetch(apiUrl, ...)`, has no timeout and no abort signal, so a backend that accepts the connection and never answers, such as one stuck waiting on the database, keeps the page on "Loading..." for as long as the browser holds the request open, and no error message appears. `postQuery` resolves every failure as data, and `page.tsx:39` reads only `data`, so nothing else ends the wait. The missing timeout predates this task. The line is in this round's diff because `API_URL` became `apiUrl`. · fixed in round 3

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (convention) apps/frontend/src/lib/graphql-client.ts:12: the `API_URL_NOT_SET` path returns a code and logs nothing. `page.tsx:51` has no message for that code, so the user sees "Something went wrong. Try again in a moment.", a retry hint for a configuration error. `progress.md:41` says "the page maps an unknown code to its generic message". A developer who runs `npm run dev` outside Compose without the variable gets that text, no console line, and no request in the network tab to point at the cause. Before the fallback was removed, the same run worked.
- [ ] (design) knowledge-base/tasks/2026-11-03-frontend-typed-query/summary.md:122: "No new environment variable is required to run the app." no longer matches `graphql-client.ts:9`. With the fallback gone, the page needs `NEXT_PUBLIC_API_URL`, which Compose sets at `docker-compose.yml:45` and `.env.example` does not list. The handover would tell a reader outside Compose that nothing needs setting.
- [ ] (correctness) apps/frontend/src/app/page.test.tsx:124: the timeout test advances the fake clock by 30 seconds in one step, so it passes for any `REQUEST_TIMEOUT_MS` up to 30 seconds and leaves the 10 second boundary untested. Advancing to 9,999 ms and asserting "Loading..." is still on screen, then 1 ms more and asserting the `alert`, would fail when the limit changes. `test-report.md:48` names the same gap.

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /b-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- `api/common/authentication.md` (api, security) → `/b-knowledge api`
- `api/common/authorization.md` (api, security) → `/b-knowledge api`
- `api/common/conventions.md` (api) → `/b-knowledge api`
- `api/common/error-codes.md` (api) → `/b-knowledge api`
- `domain/` (correctness) → `/b-knowledge domain`
- `modules/` (design) → `/b-knowledge modules`
