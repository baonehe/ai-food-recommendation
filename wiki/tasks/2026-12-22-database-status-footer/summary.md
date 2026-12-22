# Summary of database-status-footer

> [!NOTE] Draft
> Created `2026-12-22` · Updated `2026-12-22` · Kind `feature` · Risk `high`

<!-- `baozi task-advance` writes the status line from state.yml, Merged once the
     PR is merged, which closes the task. Set Updated whenever this file
     changes. -->

## What changed
<!-- Two or three sentences for the reviewer on the approach, with the main
     technology or library and why it was chosen. One compact sketch may replace
     part of them when it helps: pseudocode, a call tree, a component tree, a
     file tree, Mermaid, or a diff of one of them. Then name the files or
     decisions a reviewer must read closely. For a debugged task, copy
     progress.md's Correct hypothesis line here. -->

Mọi trang giờ có một dòng cuối trang bằng tiếng Việt, cho biết database đang hoạt động, mất kết nối, hay không liên lạc được máy chủ. Một client component trong root layout hỏi `databaseReachable` bằng TanStack Query (đã có sẵn, nên không thêm dependency) và tính khoảng chờ tiếp theo từ thời gian lần check trước, để các check bắt đầu cách nhau 60 giây. Đã bỏ cách tự viết hook với `setTimeout` vì phải làm lại phần timer, ẩn tab và unmount.

Đọc kỹ `apps/frontend/src/app/database-status-footer.tsx`, nhất là `untilNextCheck`, và `apps/frontend/src/app/layout.tsx`.

## Why
<!-- The requirement's problem in one to three sentences: who is affected and
     what happens if it stays unfixed. Add the task or ticket link when the
     requirement has one. -->

Người mở app không phân biệt được database chết với backend chết. App đã chạy thật. Đây là slice SL2 của spec health-status.

## Acceptance criteria
<!-- Every criterion from requirement.md, one line each, ticked, in the shape
     `- [x] AC<n>: <criterion> · Evidence: <test name, command output, or path>`.
     summary-check.sh refuses an id of requirement.md with no ticked line and
     Evidence. A requirement whose criteria have no ids is checked by the
     number of lines instead. -->

- [x] AC6: Every page, including the 404 page, shows the loading text and then the working text · Evidence: `apps/frontend/src/app/layout.test.tsx::renders the page and then the database status footer`, `apps/frontend/src/app/database-status-footer.test.tsx::shows checking and then the database as working`, and the server-rendered HTML of `/` and an unknown URL
- [x] AC7: A stopped database shows the disconnected text · Evidence: `apps/frontend/src/app/database-status-footer.test.tsx::shows the database as disconnected when databaseReachable is false`
- [x] AC8: A stopped, slow, or failing backend shows the unreachable text and leaves the page working · Evidence: `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable after one attempt`, `apps/frontend/src/app/layout.test.tsx::keeps the page working when the status check fails`
- [x] AC9: The footer follows the database within 70 seconds · Evidence: `apps/frontend/src/app/database-status-footer.test.tsx::starts a check 60 seconds after the previous one started when checks take 8 seconds`, `apps/frontend/src/app/database-status-footer.test.tsx::keeps the last status during a check and then follows the database down and up again`
- [x] AC11: A return to a hidden tab checks at once · Evidence: `apps/frontend/src/app/database-status-footer.test.tsx::checks at once on return to a tab hidden for more than 60 seconds`, `apps/frontend/src/app/database-status-footer.test.tsx::waits for the cycle on return to a tab hidden for less than 60 seconds`
- [x] AC12: A screen reader hears a changed status only · Evidence: `apps/frontend/src/app/database-status-footer.test.tsx::announces a changed status politely in Vietnamese`, `apps/frontend/src/app/database-status-footer.test.tsx::changes nothing in the live region when the status stays the same`

## Tests
<!-- The exact command run and its result, then what was not tested and why,
     or "Nothing left untested." -->

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 152 backend and 39 frontend tests
- lint: pass (`docker compose exec -T backend uv run ruff check && docker compose exec -T backend uv run ruff format --check && docker compose exec -T backend uv run mypy app && docker compose exec -T frontend npm run lint && docker compose exec -T frontend npm run format:check && docker compose exec -T frontend npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- The full check ran at 2026-12-22T06:32:22Z and was reused

Not tested: the footer in a real browser, the keyboard pass, an accessibility check, the return to a hidden tab, and a stopped database or backend, since the project has no `verify-` skill.

## Evidence
<!-- Copy only the kinds test-report.md holds: Base run, Measurement with Before
     and After, Visual diff or a before-and-after screenshot pair, and Live
     check. Name the exact command or evidence path. Write None recorded when
     the report holds none of them. -->

Live check:

- `databaseReachable` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/databaseReachable-success-1.log`, commit `561bdfb`
- `cors` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/cors-success-1.log`, commit `561bdfb`
- `databaseReachable` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/databaseReachable-failure-1.log`, commit `561bdfb`
- `footer-ssr-home` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/footer-ssr-home-success-1.log`, commit `561bdfb`
- `footer-ssr-unknown-url` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/footer-ssr-unknown-url-success-1.log`, commit `561bdfb`

## Merge danger
<!-- Copy plan.md's Blast radius word for word, including None. -->

The change is safe because of one fact: TanStack Query restarts its interval at each result and shares a check in flight, so our function keeps starts 60 seconds apart. It reached rung 4. A throwaway script ran the installed query-core 5.105.3 with 600 ms standing for 60 seconds:

| Case | Gaps between starts, in ms |
| --- | --- |
| Checks of 80 ms, standing for 8 seconds | 602, 601, 599, 601 |
| Hidden from 0.2 to 2.5 cycles | 1502, the moment of return, then 601 |
| Hidden from 0.2 to 0.6 cycles | 601 |
| First check held for 2 cycles | 1210, then 600 and 599 |

The script set `focusManager` by hand and used no React and no browser. The tests of item 2 and the live drive cover those.

- `apps/frontend/src/app/page.tsx`: shares the `QueryClient` and the generated types. It keeps its own query key, and codegen only adds a document. Checked by reading; its tests render without the layout, so their counts of requests and status elements hold
- `apps/frontend/src/app/providers.tsx`: unchanged, and the footer sits inside it for the `QueryClient`. Checked by reading
- No file imports `apps/frontend/src/app/layout.tsx`; Next.js applies it to every route and to the default 404 page. Checked by search, and the 404 page by the live drive
- Backend: one more public read per visible tab per minute, each reaching the database. Checked against `apps/backend/app/services/database_status.py:8-9,36-49`, which caps concurrent checks at 4 per event loop and each check at 8 seconds

## Handover checklist
<!-- From the Handover checklist in TESTING.md, each ticked. -->

- [x] Acceptance criteria: each is covered by a test. Not verified: the browser behavior, with no live screen drive
- [x] Lint, type check, tests, build: all pass
- [x] Architecture, design system, API contract: `review.md` has no open 🔴 finding
- [x] Tests for new behavior: 18 footer tests and 2 layout tests
- [x] Secrets: the final check found none
- [x] Documentation: `docs/architecture/frontend.md` and `wiki/TESTING.md` updated

## How to check
<!-- summary:optional
     The line `summary-sections.sh --how-to-check <project-dir> <task>` prints,
     unchanged. It says what the reviewer does at this task's risk. An older
     summary.md without this section still passes summary-check.sh. It stays
     out of the PR body. -->

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking
<!-- The lines from Decisions made without asking in progress.md, or "None."
     when it holds none. -->

- The tests advance fake timers 1 ms past a cycle or a timeout, because TanStack Query delivers a result on a 0 ms timer. To undo, edit `database-status-footer.test.tsx`
- The frontend architecture page puts the query document at `widgets/database-status/api/` and `layout.test.tsx` at `app/` as R2 targets. To undo, edit section 10 of `docs/architecture/frontend.md`

## Wiki updates
<!-- Every patch applied, skipped, or deferred, or "none" if there were no
     gaps. Record skipped and deferred ones here so the next task can pick
     them up. -->

Deferred, for `/baozi-wiki`:

- `wiki/ARCHITECTURE.md`, Frontend layers, the `widgets` row: change `` `app-header` `` to `` `app-header`, `database-status` ``

## Rollback
<!-- Open with One-way or Two-way, then copy the plan. A revert alone is
     two-way. A migration, deleted data, or a changed public contract is
     one-way. -->

Two-way. Revert commit: không đổi data, schema hay public contract.

## Deployment
<!-- What must happen for this to run: new environment variables, commands to
     run such as a migration or a package install, and their order. "None."
     when nothing is needed. -->

Không có biến môi trường hay lệnh mới. Backend có `databaseReachable` phải chạy trước frontend, nếu không mọi người thấy "Không liên lạc được máy chủ".

## After merge
<!-- summary:optional
     What to do once the PR is merged, when the change goes out behind a flag
     or a staged rollout: the step that turns the flag on, the number to watch,
     the sign that means roll back, and the rollback steps, copied from
     plan.md's Rollout when it has one, else its Rollback and Risks, and from
     the Rollout review in review.md.
     Leave it empty when the change needs no follow-up after the merge. Baozi
     turns no flag on and rolls nothing back; this tells the people who do.
     /baozi-open-pr copies it under the Deployment heading of the PR.
     An older summary.md without this section still passes summary-check.sh. -->

- Release backend có `databaseReachable` trước, hoặc xác nhận Render đã phục vụ field này ngay sau khi merge
- Mở app thật và kiểm tra footer ghi "Cơ sở dữ liệu: hoạt động". Nếu Render deploy xong mà không đúng thì revert commit
- Ghi ai theo dõi release và dấu hiệu nào thì rollback vào `wiki/SCOPE.md` bằng `/baozi-wiki scope`

## Open items

- Danger: Before rollout, release the backend with `databaseReachable` first, or confirm Render serves it right after the merge, because until then every visitor reads "Không liên lạc được máy chủ"
- Danger: Before rollout, record who watches a release and what triggers a rollback in `wiki/SCOPE.md`, which has no `How a release reaches production, who watches it, and what triggers a rollback` section, with `/baozi-wiki scope`
- Danger: nếu một lần merge đưa cả hai slice lên, frontend có thể chạy trước backend, và mọi người thấy "Không liên lạc được máy chủ" cho tới khi Render deploy xong
- Danger: backend Render đang ngủ sẽ hiện "Không liên lạc được máy chủ" cho tới lần check sau
- Test Result: chưa drive footer trên trình duyệt thật, gồm trang 404, quay lại tab ẩn, dùng bàn phím và kiểm tra accessibility
- Test Result: chưa drive live trường hợp database dừng và backend dừng
- Test Result: dòng "Acceptance criteria" của handover checklist chưa được xác nhận trên trình duyệt
- Test Result: 🟢 `neverAnswer` trong test của footer lặp lại stub của `page.test.tsx`
- Test Result: 🟢 dòng `widgets` trong `wiki/ARCHITECTURE.md` chưa có `database-status`
- Test Result: phần Merge danger (chép từ plan) nói live drive kiểm tra trình duyệt thật, nhưng trình duyệt chưa được drive; trang 404 chỉ được kiểm tra trên HTML do server render

## Cost
<!-- summary:optional
     What `baozi task-cost . <task>` prints, unchanged: the sessions, turns,
     and active time of the task, and its tokens by model, the subagents apart.
     "Not recorded." when it exits 1. It stays out of the PR body.
     An older summary.md without this section still passes summary-check.sh. -->

Sessions 2 · Turns 6 · Active time 27m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 48 | 110,639 | 1,789,942 | 32,200 |
| `claude-sonnet-5-6` | 107 | 157,494 | 5,783,987 | 30,025 |
| `claude-opus-5-6`, subagents | 22 | 138,755 | 292,362 | 20,878 |
| `claude-sonnet-5-6`, subagents | 160 | 483,028 | 3,220,064 | 65,095 |
| Total | 337 | 889,916 | 11,086,355 | 148,198 |

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
