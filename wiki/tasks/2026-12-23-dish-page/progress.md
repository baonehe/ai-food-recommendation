# Progress on dish-page

> [!SUCCESS] Complete
> Created `2026-12-23` · Updated `2026-12-23` · Started at `398199639d1c546be5d3107e31a2efb6473d2256`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Show the dish. Add the `Dish` query, which takes `$id: ID!` and returns `name` and `spiceLevel`, run codegen, and add the page with its `loading` and `value` states. The query key is `["dish", id]` and `staleTime` is `Infinity`, as on the home page, and `networkMode` is `"always"`, as in the footer, so an offline browser gets an answer. The level becomes a word through a `Map`, and the name is an `h1` with `lang="vi"`, rendered as text. The tests cover the four levels, the pending request, the query and the `id` variable sent, and a name that holds HTML. The item ends with a run in the browser: `/dishes/<id>` of a dish in the local database shows its name and level (AC1, AC2)
- [x] 2. Show the failures. Move `ERROR_MESSAGES` and `FALLBACK_MESSAGE` from the home page into `messageFor(code: string): string` in `src/lib/error-messages.ts`, use it on both pages, and add the `error` state. The tests cover `DATABASE_UNAVAILABLE`, an unknown code, no network, an offline browser through `onlineManager`, no network with the id "abc", a null dish, and the levels -1, 4, and null, each with no raw text, name, or level on the page. The home page tests stay unchanged and guard AC6 (AC3, AC5, AC6)
- [x] 3. Record the page in the documents. Add `/dishes/[id]` to the route table of `docs/technical-design.md`. In `docs/architecture/frontend.md`, add the page to the folder tree, add the page, its test, its query, and the error texts with their test to the R2 move table, and point both the "Source today" line of the error texts and the `shared/api` line of the tree at `src/lib/error-messages.ts`. In the same file, name the page among the `_pages` slices, the components that keep the result-object style, and the test files of today. In `docs/roadmap.md`, add to M3 that this page must change when `dish` goes behind a token, and to M6 that this page gets Vietnamese copy. In `docs/architecture/README.md`, add the page to the debt row of the English copy. The test reads the four documents (AC7)
- [x] 4. Show the missing dish. Stop and ask the project owner for the text of Q1 before writing the test or the code. Until then these two codes show the fallback text of item 2, and the task is not handed over. Then add the `notFound` state with that text for `NOT_FOUND` and `BAD_REQUEST`, announced as an alert (AC4, AC5)

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- Item 1 reads the id with `use(params)`, as the documentation of the installed Next.js 16.4.4 shows for a client page: https://nextjs.org/docs/app/api-reference/file-conventions/dynamic-routes. To undo it, read the id with `useParams`.
- The local database holds no dish, so the browser run of item 1 needs temporary rows. One restaurant (id 990001, code `tmp-dish-page`) and four dishes (ids 990010 to 990013, levels 0 to 3) were inserted with fixed ids and deleted when the browser was refused. The retry must insert them again and delete them after the run.
- Items 2 and 3 were built while item 1 waits for its browser run, because neither needs a browser. Item 1 stays unticked. To undo it, revert the files of items 2 and 3.
- The R2 move table names the target slice `_pages/dish`, with `DishPage.tsx`. To undo it, rename the slice in `docs/architecture/frontend.md`.
- The debt row in `docs/architecture/README.md` also names `apps/frontend/src/lib/error-messages.ts`, because the English error texts live there now.
- Q1 is answered by the project owner on 2026-12-23, in the arguments of `/baozi-build`: the text is "This dish does not exist." Item 4 uses it word for word.
- The project owner refused `browser-use` and the developer's Chrome on 2026-12-23, and asked for a script that starts `google-chrome --headless` with a temporary profile. `live/drive.mjs` is that script. The owner approved temporary rows in the local database if they are deleted afterwards, and the script deletes them.
- The `retry:` line of item 1 is cleared without a run by this session. The developer ran `live/drive.mjs` for all five groups on 2026-12-23 and asked that it not run again. The five logs in `live/` end with `RESULT pass`, and `levels.log` shows the four names and levels and the temporary rows deleted. To undo it, untick item 1 and run the script again.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- `simplify` changed two test files: a helper `expectOnlyAlert` in `apps/frontend/src/app/dishes/[id]/page.test.tsx`, and one lookup of the "Design patterns" subsections in `tests/test_ci_workflow.py`.
- `simplify` skipped the null check of `dish` in `apps/frontend/src/app/dishes/[id]/page.tsx`, because it validates the API's reply.
- `simplify` skipped the app's `Providers` in the dish test, because the plan names the fresh `QueryClient` as the pattern.
- `simplify` skipped `line_starting` for two more lookups in `tests/test_ci_workflow.py`, because the prefix would be more fragile.
- `simplify` skipped `networkMode: "always"` as a default in `apps/frontend/src/app/providers.tsx`, because the file is outside the scope and the home page would behave differently offline.
- The live screenshots show the Next.js development badge with "1 Insight". Its cause was not looked into.

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

- None.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
