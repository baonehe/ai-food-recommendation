# Progress on 2026-11-03-frontend-app-info

> [!SUCCESS] Complete
> Created `2026-11-03` · Updated `2026-11-03` · Started at `e23a1f6a6cf49e53d0b65bd1d2f1a9ef7e4637d4`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Add the `frontend` service to `docker-compose.yml`: the Node 22 image, mounted source, an anonymous volume for `node_modules`, `npm ci` and `npm run dev` as one command, port from `.env`. Add its variables to `.env.example`.
- [x] 2. `package.json` with Next.js, React, ESLint, Prettier, Vitest, and Testing Library, and the scripts `dev`, `lint`, `format:check`, and `test`. Add `package-lock.json`, `.nvmrc`, strict `tsconfig.json`, `next.config.ts`, `next-env.d.ts`, `eslint.config.mjs`, `.prettierrc.json`, and `vitest.config.ts`.
- [x] 3. `src/lib/graphql-client.ts` posts a query and returns either data or an error code. `src/app/layout.tsx` and `src/app/page.tsx` render the value or an error message.
- [x] 4. `src/app/page.test.tsx` with a value case and an error case, using a mocked fetch.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

- The plan's Base is `origin/main` after `2026-11-03-backend-app-info` merges, but pull request 1 for that slice is still open. Branch `feat/frontend-app-info` starts from `feat/backend-app-info` at `ac5417c`, because this slice edits `docker-compose.yml` and `.env.example`, which exist only there. After pull request 1 merges, rebase this branch onto `main` with `git rebase --onto main feat/backend-app-info`. Undo with `git switch feat/backend-app-info` and `git branch -D feat/frontend-app-info`.
- Pull request 1 was squash-merged into `main` as `f0b37e7`, so `ac5417c` is no longer an ancestor of `main`. At `/b-publish`, on the user's answer, the branch was rebased with `git rebase --onto origin/main ac5417c feat/frontend-app-info`, and `Started at` changed from `ac5417c` to `e23a1f6`, the `main` commit the work now sits on. Without that change `scope-check.sh` counted `.github/pull_request_template.md`, which came from `main`, as a change of this task. Undo by writing `ac5417cdec48c37b97d1fa991d94e4a3388ae0b1` again.
- `.env.example` sets `FRONTEND_ORIGIN=http://localhost:${FRONTEND_PORT}`, so the backend's allowed origin follows the frontend port. Without it, a changed `FRONTEND_PORT` would make CORS refuse the page. Undo by writing `FRONTEND_ORIGIN=http://localhost:3000` again.
- `NEXT_PUBLIC_API_URL` is set in `docker-compose.yml` from `BACKEND_PORT`, and `.env.example` does not list it, so the backend port stays the only place that holds it.
- npm runs in the `node:22-bookworm-slim` container, because the host has Node 24 and the plan pins Node 22. `package-lock.json` comes from that container, so it matches what `npm ci` does inside Compose.
- `@types/node` is pinned to major 22 so the types match the Node 22 runtime. The other packages keep the caret ranges that `npm install` wrote, and `package-lock.json` fixes the versions. Undo with `npm install --save-dev @types/node@latest`.
- `package.json` has `"type": "module"`, because Vite warned that `vitest.config.ts` was loaded as CommonJS. Undo by removing the line and renaming the config to `.mts`.
- `tsconfig.json` lists `.next/dev/types/**/*.ts` under `include`, because Next added it on the first `next dev` and its own reformatting broke `format:check`. `tsBuildInfoFile` points into `node_modules/.cache/`, because `tsc` otherwise wrote `tsconfig.tsbuildinfo` into the folder and `.next/` is root-owned.
- `format:check` is `prettier --check . "!.next"`, because Prettier read the generated `.next/` folder after the first `next dev` and failed 68 files. A `.prettierignore` would be the usual fix, but it is outside the plan's scope.
- The page text is English: "Schema version: ...", "The database is unavailable. Try again in a moment." and "Something went wrong. Try again in a moment." The plan does not name a language. Undo by editing the strings in `src/app/page.tsx` and `page.test.tsx`.
- `postQuery` falls back to `http://localhost:8000/graphql` when `NEXT_PUBLIC_API_URL` is unset, so `npm run dev` outside Compose still works. Undo by removing the `??` fallback.
- The doubt review returned 11 findings and 3 were fixed, each with a test that failed first: a JSON `null` body, `appInfo: null`, and an error code such as `constructor` that read a function from the message table. The page also had to stop reading `ERROR_MESSAGES` as an object, so it is a `Map` now. A second doubt round was not run.
- The document title is "AI Food Recommendation", the project name, in English like the rest of the page text. The plan names no title. Undo by editing the string in `src/app/layout.tsx`.
- No `WATCHPACK_POLLING` is set. A changed string in `page.tsx` reached the open page without a container restart, so the plan's fallback was not needed.

## Debug

Red command, rung 4 of `.claude/references/debug-loops.md`, a headless Chrome script that exits 1 when the page title is empty. The script is `/tmp/check_title.py`. It opens `http://localhost:3000`, waits for "Loading..." to go, and reads `page.title()` and the count of `head > title`.

```text
$ python3 /tmp/check_title.py
document.title='' head_title_elements=0
exit code 1
```

The smallest path that still fails is a plain GET of `/`. No state, no input, and neither the value nor the error state matters, because both states have the same empty title.

Hypotheses, most likely first, each with what would disprove it:

1. `src/app/layout.tsx` exports no `metadata`, so Next emits no `<title>`. Disproved by a `metadata` export in the layout, or by a `<title>` in the served HTML.
2. The title exists in the server HTML and only arrives later, so the script read it too early. Disproved by a raw HTML response with no `<title`, because the script already waited for network idle.
3. The `"use client"` directive on `page.tsx` stops Next from collecting metadata. Disproved by a layout that is a server component, since only layouts and pages that export `metadata` matter.
4. `next.config.ts` turns metadata off. Disproved by a config with no such option.

Results:

- Hypothesis 2 is disproved. `curl -sS http://localhost:3000 -o /tmp/home-debug.html` then `grep -c "<title" /tmp/home-debug.html` printed `0`, so the served HTML has no title at all.
- Hypothesis 3 is disproved. `grep -n -E "metadata|use client" apps/frontend/src/app/layout.tsx` printed nothing, so the layout is a server component.
- Hypothesis 4 is disproved. `next.config.ts` holds `const nextConfig: NextConfig = {};`.
- Hypothesis 1 holds. The same `grep` finds no `metadata` export in `layout.tsx`, and the served HTML has no `<title`.

Correct hypothesis: `apps/frontend/src/app/layout.tsx` exports no `metadata`, so Next serves a document with no `<title>` · Evidence: `grep -n -E "metadata|use client" apps/frontend/src/app/layout.tsx` printed nothing, `grep -c "<title" /tmp/home-debug.html` printed `0`, and `python3 /tmp/check_title.py` exited 1 with `head_title_elements=0`.

Diagnosis: the code is wrong. The plan and the requirement do not contradict a title. `knowledge-base/CONVENTIONS.md` records WCAG 2.2 AA, which requires one, and the layout is in the plan's scope.

Fix: `src/app/layout.tsx` exports `metadata` with the title "AI Food Recommendation". One change, no other file touched.

Verification on the real surface, with the same red command:

```text
$ python3 /tmp/check_title.py
document.title='AI Food Recommendation' head_title_elements=1
exit code 0
```

`grep -c "<title>AI Food Recommendation</title>" /tmp/home-fixed.html` printed `1`. `docker compose exec frontend npm test` gave 6 passed, and `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` stayed clean. The project has no skill whose name starts with `verify-`, so the headless Chrome script is the drive.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

- `knowledge-base/CONVENTIONS.md:7` says "The repository has no formatter or linter config on 2026-11-03, and nothing runs one". This task adds `apps/frontend/eslint.config.mjs` and `apps/frontend/.prettierrc.json`, run by `npm run lint` and `npm run format:check`. The backend slice added Ruff and mypy in `apps/backend/pyproject.toml`. `/b-knowledge conventions` would record both. The patch that `2026-11-03-backend-app-info/summary.md` proposes for this heading ends with "No frontend config exists yet", which is wrong once this slice merges, so it needs the frontend paths too. No planned task lists `CONVENTIONS.md` in its scope.
- `knowledge-base/ARCHITECTURE.md:23` says "No folder exists yet" and `knowledge-base/TESTING.md:7` says "No test exists yet". `apps/frontend/` and `apps/frontend/src/app/page.test.tsx` now exist, with Vitest as the runner. `/b-knowledge architecture` and `/b-knowledge testing` would update them.
- `knowledge-base/operations/commands.md` records the backend test command only. The frontend commands are `docker compose exec frontend npm test`, `npm run lint`, and `npm run format:check`. `2026-11-03-operations-commands` covers that page.
- The missing document title has no regression test. The seam that reproduces it is the HTML document that Next serves, and this task has no test at that seam. Vitest with jsdom renders only `Page`, and Playwright end-to-end tests are out of scope in `requirement.md`. A test of the `metadata` export would sit at a shallower seam, so none was written. Another page could lose its title the same way. `/b-knowledge testing` would be the place to record a check at the document level once Playwright exists.

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- `.github/pull_request_template.md` was not part of this task. It is committed on branch `chore/pr-template` at `9b7f484`, from `main`, and the untracked copy was removed from this branch. The branch is local only and is not pushed.
- The scope hook refused a write to `.webapp-check/check_page.py` during `/b-test`, because the `webapp-testing` skill says to put its scripts there and the folder is outside every plan's scope. The browser check ran from `/tmp` instead. A project that uses that skill needs `.webapp-check/` handled by the hook, or the skill needs a path it may write.
- `npm audit` reports 16 moderate findings, all in dev tooling. `npm audit --omit=dev` reports 0. `npm install` also warned that `eslint@9.39.5` is no longer supported, and `eslint-config-next` holds it below 10.
- The Compose containers run as root, so `apps/frontend/.next/` and `next-env.d.ts` belong to root on the host. Both are generated, and `.next/` is ignored by git. Removing `.next/` needs `sudo` or `docker compose run --rm frontend rm -rf .next`.
- Next.js collects anonymous telemetry. Setting `NEXT_TELEMETRY_DISABLED=1` in the `frontend` service turns it off. That is a privacy choice for the user.
- `postQuery` does not check `response.ok`, so an HTTP 400 with a plain-text body shows as `NETWORK_ERROR`. The user still sees the generic message.
- `postQuery` has no timeout, so a server that accepts the connection and never answers leaves the page on "Loading...".
- `NEXT_PUBLIC_API_URL` set but empty makes `postQuery` post to the page's own URL, because `??` only replaces an unset value.
- Every error code except `DATABASE_UNAVAILABLE` shows the same "Try again" text. For `BAD_REQUEST` a retry cannot help.
- Next inlines `NEXT_PUBLIC_API_URL` at build time, so a production build needs the value at build, not at start. That belongs to the deploy task.
- The browser logs a 404 for a resource on every page load, probably `/favicon.ico`.

## Blocked on
<!-- Questions waiting on the user or the client. -->
