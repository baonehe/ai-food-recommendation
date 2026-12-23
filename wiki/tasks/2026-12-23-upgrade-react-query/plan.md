# Plan for upgrade-react-query

> [!SUCCESS] Approved
> Created `2026-12-23` · Updated `2026-12-23` · Kind `upgrade` · Risk `high` · Requirement `1222446963 4346`

> [!SUMMARY]
> Move `@tanstack/react-query` from 5.105.3 to 5.108.9 in the manifest and the lockfile, and change no source or test file. The existing tests run the real library, so they show whether the app still behaves the same.

## Agreed scope

The user asked for the recommendation on every open choice and for one approval question, so the yes to this plan agrees this scope:

- Modify `apps/frontend/package.json` and `apps/frontend/package-lock.json`
- In scope: `@tanstack/react-query` and `@tanstack/query-core` at 5.108.9, with the home page and the footer behaving as before
- Out of scope: every source and test file, every other dependency, the devtools, APIs that only the new version offers, and `ruff`

## Options considered

### Option A: install the exact target with npm in the frontend container

Run `npm install --package-lock-only @tanstack/react-query@5.108.9` in the running `frontend` container. npm writes `^5.108.9` to the manifest and moves the two `@tanstack` entries of the lockfile. The packages themselves change at the next container start, which runs `npm ci`.

Cost: the manifest range changes too, so the diff has two files. The command must run in the container, because the host's npm may write the lockfile differently.

### Option B: `npm update @tanstack/react-query` inside the current range

The range `^5.105.3` already allows 5.108.9, so npm could move the lockfile alone and leave the manifest as it is.

Cost: AC1 fails, because the range still starts at 5.105.3. npm also takes whatever is newest on the day of the build, which may no longer be 5.108.9.

### Recommendation

Option A, because it names the target version, so a release after the lookup cannot move it, as AC1 asks.

## Breakdown

1. Move `@tanstack/react-query` to 5.108.9, with the home page and the footer behaving as before (AC1, AC2, AC3, AC4, AC5, AC6). No test: only the manifest and the lockfile change, and the existing tests that guard the behavior pass before and after

The steps of item 1, in order:

- Read the `@tanstack/query-core` changelog from 5.105.3 to 5.108.9, with the user's permission for the lookup. Stop and ask when an entry breaks or changes `refetchInterval`, `staleTime`, focus, `networkMode`, or a default
- Run the lockfile-only install of Option A, after the user allows it
- Read `git diff dev -- apps/frontend/package.json apps/frontend/package-lock.json`. It may change only the range in both files and the lines of the two `@tanstack` entries. Their `resolved` addresses stay on `registry.npmjs.org`, and neither gains `hasInstallScript`
- Run `docker compose restart frontend`, and read the output of that start with `docker compose logs --since <restart time> frontend`
- Run `npm audit signatures` in the container. It must report no invalid signature or attestation for a `@tanstack` package
- Run the frontend tests, before any live drive and only after the restart, since the old version is installed until then
- Drive the home page and the footer in a browser, as **Proof** says, then start Postgres and the backend again

## Proof

- AC1 → the diff of `apps/frontend/package.json` and `apps/frontend/package-lock.json` against `dev`, with `npm ls @tanstack/react-query @tanstack/query-core` in the container printing 5.108.9 for both
- AC2 → the log since the restart of the `frontend` container: `npm ci` finishes, `next dev` starts after it, which the `&&` in `docker-compose.yml:50` allows only on exit 0, and no peer dependency warning names `@tanstack`
- AC3 → the `check:`, `full suite:`, and build `command:` lines of `wiki/operations/commands.md`, each with its exit code, before handover. The `ci` workflow runs on the pull request, so its result comes after the handover
- AC4 → live drive `home page: whole stack running`, and `apps/frontend/src/app/page.test.tsx::shows the schema version that appInfo returns`
- AC5 → live drive `footer: stop Postgres, then start it again`, in one visible tab that is never reloaded, and `apps/frontend/src/app/database-status-footer.test.tsx::keeps the last status during a check and then follows the database down and up again`
- AC6 → live drive `footer: stop the backend`, in one visible tab that is never reloaded. Only this drive proves the change from a working footer. `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable after one attempt` starts from the loading text

The AC5 and AC6 drives take the longest wait, not a lucky one. Stop each service, and start Postgres again, right after a check completes in the network panel. Record the seconds until the text changes and the gap between request starts, which stays about 60 seconds.

## Constraints met

- C1 → the branch `chore/upgrade-tanstack` starts at `dev`, and the pull request targets `dev` (item 1)
- C2 → no test file is in **Files to touch** (item 1)
- C3 → the lockfile diff is read before the new packages are installed, and the build stops when an entry outside `@tanstack` changes version. The target's only dependency is `@tanstack/query-core` 5.108.9, and its `react` peer range `^18 || ^19` accepts the locked 19.3.1 (item 1)
- C4 → two files (item 1)

## Open questions answered

- Q1 → 5.108.9, published 2026-12-18, as the developer read npm's `latest` tag on 2026-12-23. The react-query changelog from 5.105.3 to 5.108.9 lists only Patch Changes, so no breaking change there. The `@tanstack/query-core` changelog is unread, and item 1 reads it before the install

## Files to touch

<!-- scope:begin -->
- `apps/frontend/package.json`: the range starts at 5.108.9
- `apps/frontend/package-lock.json`: resolves the two `@tanstack` packages to 5.108.9
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/package.json:14-19`: dependencies use a caret range, which `npm install` keeps by default
- `docker-compose.yml:47-57`: the container's Node 22 and npm 10.9.9 own the install, and `node_modules` is a volume the host does not see. A changed lockfile reaches a running container only through an install or a restart

## Blast radius

The upgrade is safe if one fact still holds in 5.108.9: the library restarts `refetchInterval` when a result arrives, calls our function with the query, and skips the refetch while the tab is hidden. The footer's 60-second cycle rests on it.

- For 5.108.9 the fact is `unproven`, because installing needs the user's permission and this plan installed nothing
- In 5.105.3 it was read in `node_modules/@tanstack/query-core/src/queryObserver.ts:534-566`
- Item 1 proves it for 5.108.9. The footer's tests use the real library with no module mock, and assert the start times, the hidden tab, and recovery

Dependents, found by a search for every `@tanstack` import:

- `apps/frontend/src/app/database-status-footer.tsx:44-51`: uses `staleTime` and `refetchInterval` as functions, `retry: false`, and `networkMode: "always"`. Checked by the 12 tests of `database-status-footer.test.tsx`, and its `Query` type by `tsc`
- `apps/frontend/src/app/page.tsx:37-41`: uses `staleTime: Infinity` and reads only `data`. Checked by `page.test.tsx`, which counts requests on refocus and across two pages
- `apps/frontend/src/app/providers.tsx:7`: a `QueryClient` with the library's defaults, so a changed default would reach it. Checked by both test files and `layout.test.tsx`
- `focusManager` and `onlineManager` in `page.test.tsx:4-8` and `database-status-footer.test.tsx:4`: a renamed export fails the import
- The `ci` workflow and Vercel install from the same lockfile. The workflow checks the first. A Vercel preview, when the pull request gets one, checks the second, but not the footer, because the backend's CORS setting refuses preview addresses

Cleared: npm 10.9.9 in the container rewrites today's lockfile byte for byte, so C3's narrow diff is possible. It was run offline on a copy in a temporary folder, with the current versions.

## Answered up front

- Base: `dev`
- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Questions the build may raise: when a test, the type check, or the build fails only on 5.108.9, stop and ask before editing a source or test file, since neither is in scope. When npm moves a package outside `@tanstack`, stop, as C3 says

## Test seams

- The rendered footer and page with `fetch` stubbed and the real library: catches a changed schedule, retry, default, or export. Misses a real browser's visibility and timers
- `tsc --noEmit` and the production build: catch a changed type and a bundling failure. Miss behavior
- The live drive in a browser: catches what the stubs miss. It runs by hand and does not guard later changes

## Abuse cases

- A package tampered with on the way, or served from another address: the `resolved` addresses, the `integrity` hashes that `npm ci` checks, and `npm audit signatures` → item 1
- A compromised release that adds an install script: the `hasInstallScript` check in the lockfile diff → item 1

No check here catches malicious code inside a properly signed release.

## Upgrade

- Package: `@tanstack/react-query`
- From: `5.105.3`
- To: `5.108.9`
- Codemod: None: the react-query changelog names no breaking change, so there is nothing to rewrite
- Breaking: `useInfiniteQuery` infers the type of `data.pageParams` from `initialPageParam` → none in this code
- Breaking: cache notifications for fetching counts and mutation state are coalesced, which `useIsFetching`, `useIsMutating`, and `useMutationState` would see → none in this code
- Breaking: a change in `@tanstack/query-core` that the react-query changelog does not list → `apps/frontend/src/app/database-status-footer.tsx:44`, and `database-status-footer.test.tsx` shows whether it matters

## Risks

- Riskiest: item 1, because the footer's 60-second cycle rests on how query-core schedules `refetchInterval`, which nobody has run on 5.108.9 yet
- The separate changelog of `@tanstack/query-core` was not read, because the lookup was not permitted while planning. The developer's lookup covers the react-query one. Item 1 reads it first, and the tests run that code
- 5.108.9 was published on 2026-12-18, five days before this plan, so a fault in it may not be reported yet
- AC5 and AC6 stop Postgres and the backend of the local stack for a few minutes, so nothing else can use that stack then
- Risk is `high` because `baozi risk-areas` puts this change in the security domain. The change itself is two packages, and a revert undoes it

## Rollback

Two-way. Revert the commit.

- Locally, restart the `frontend` container, so `npm ci` installs 5.105.3 again
- In production, the revert goes through `dev` into `main`, and Vercel deploys it after the merge, as `docs/deploy.md:26` says. Then check the home page and the footer on the production address

No stored data or public contract changes: the query cache lives only in the browser tab's memory.

## Related

- [Requirement](requirement.md)
- [Commands](../../operations/commands.md)
- [Testing](../../TESTING.md)
- [The database status footer plan](../2026-12-22-database-status-footer/plan.md)
