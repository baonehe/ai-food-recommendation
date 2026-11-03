# Review of 2026-11-03-frontend-app-info

> [!SUCCESS] Cleared
> Created `2026-11-03` · Updated `2026-11-03` · Skills `accessibility · api · comments · convention · correctness · data · design · performance · requirement · security` · Reviewer `bao-reviewer` · Round `2` · Commit `ac5417cdec48c37b97d1fa991d94e4a3388ae0b1`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, bao-reviewer when
     /b-review dispatched it. Only a task:n-a review says none.
     Round counts the /b-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran, the point the next round diffs from. -->

`review-delta.sh` printed `delta` with base `ac5417c`, the Round 1 commit. HEAD is still `ac5417c`, so the work stays uncommitted, and the change under review is the same set of files as in Round 1: the diff of `docker-compose.yml` and `.env.example`, and the untracked files under `apps/frontend/`. The code under `apps/frontend/` has the same line numbers as in Round 1. Since Round 1, `progress.md` gained Discoveries entries, and this round checked them against the knowledge-base pages they name. The backend slice from pull request 1 is not reviewed again.

## 🔴 Blocking

- [x] (correctness) apps/frontend/package.json:8: the change adds ESLint and Prettier, with `eslint.config.mjs`, `.prettierrc.json`, and the `lint` and `format:check` scripts, while `knowledge-base/CONVENTIONS.md:7` still says "The repository has no formatter or linter config on 2026-11-03, and nothing runs one" and line 9 says to replace that line "when they land". Neither the page nor **Discoveries** in `progress.md` records the change, and no later walking-skeleton slice lists `CONVENTIONS.md` in its scope (`2026-11-03-operations-commands` covers only `operations/commands.md` and `operations/setup.md`), so a session that reads the recorded standard for the lint and format config is told none exists while two config files and two scripts do, and the page stays wrong after the skeleton ships. The backend slice already left the line stale for Ruff and mypy. The design domain raises the same stale-doc question, and `knowledge-base/ARCHITECTURE.md:23` ("No folder exists yet") is stale for `apps/frontend/` the same way. · fixed in round 2

## 🟡 Should fix

- [ ] (correctness) apps/frontend/src/lib/graphql-client.ts:9: no test covers the branch that reads `NEXT_PUBLIC_API_URL`. The value test at `page.test.tsx:26` pins the fallback `http://localhost:8000/graphql`, and the Chrome check ran with `BACKEND_PORT=8000`, where both branches give the same URL. `knowledge-base/TESTING.md:34` asks for at least one test per new behavior. With `BACKEND_PORT=8001` in `.env`, a typo in the variable name would pass all 6 tests and the page would post to port 8000 and show "Something went wrong". The plan's Test seams hand wiring to the manual run, so this is not graded 🔴.
- [ ] (convention) apps/frontend/src/lib/graphql-client.ts:26: the `catch` turns every thrown error into `NETWORK_ERROR` and records nothing. A response body that is not JSON, such as an HTML 502 from a proxy, then shows the generic message and leaves no trace in the browser console that the body failed to parse. `CONVENTIONS.md` records no frontend logging rule, so this compares against the skill question alone.
- [ ] (accessibility) apps/frontend/src/app/page.tsx:55: the value replaces "Loading..." in a plain `p` with no live region, while the error state at line 52 uses `role="alert"`. A screen-reader user who hears "Loading..." gets no notice when the schema version arrives. WCAG 2.2 SC 4.1.3 (Status Messages) may cover this, because "Loading..." is a waiting-state message, but the value loads with the page and follows no user action, so the failure is arguable and this stays 🟡. `test-report.md` records the same observation.

## 🟢 Suggestion

## Standards not recorded

- `api/common/authentication.md` (api, security), missing → `/b-knowledge api common authentication`
- `api/common/authorization.md` (api, security), missing → `/b-knowledge api common authorization`
- `api/common/conventions.md` (api), missing → `/b-knowledge api common conventions`
- `api/common/error-codes.md` (api), missing → `/b-knowledge api common error-codes`
- `domain/` (correctness), missing → `/b-knowledge domain`
- `modules/` (design), missing → `/b-knowledge modules`

The 🔴 finding is fixed by the first Discoveries entry in `progress.md`. It quotes `CONVENTIONS.md:7`, names the frontend and backend config files, names `/b-knowledge conventions`, and says no planned task lists `CONVENTIONS.md` in its scope. A search of every `plan.md` under `knowledge-base/tasks/` confirms that last claim. The second entry records `ARCHITECTURE.md:23` and `TESTING.md:7` and names `/b-knowledge architecture` and `/b-knowledge testing`. The third entry records that `operations/commands.md` lists only the backend test command, and `2026-11-03-operations-commands/plan.md:32` has that page in its scope. The quote from `2026-11-03-backend-app-info/summary.md:82` matches the file. No entry raised a new finding.

The api and security domains ran in degraded mode and found no inconsistency within the diff. The change adds no route, resolver, or auth code. The data domain found nothing, because the change has no migration, query, or model.

Comments: 1 read, 0 decision, 0 code, 1 contract. The one comment is the generated header of `apps/frontend/next-env.d.ts:6`.

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Progress](progress.md)
- [Test report](test-report.md)
