# Summary of upgrade-react-query

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Kind `upgrade` · Risk `high`

## What changed

`@tanstack/react-query` và `@tanstack/query-core` chuyển từ 5.105.3 lên 5.108.9, bản mà tag `latest` của npm chỉ tới ngày 2026-12-23. Lệnh `npm install --package-lock-only @tanstack/react-query@5.108.9` ghi đúng phiên bản đó vào manifest và lockfile, không package nào khác đổi phiên bản. Cách dùng `npm update` đã bị bỏ, vì nó giữ khoảng phiên bản cũ và có thể lấy một bản mới hơn.

Không file source hay test nào thay đổi.

Cần đọc kỹ `apps/frontend/package-lock.json`: chỉ khoảng phiên bản và hai mục `@tanstack` thay đổi, `resolved` vẫn trỏ về `registry.npmjs.org`, và không mục nào có `hasInstallScript`.

## Why

Đây là bảo trì định kỳ do project owner yêu cầu. Không có lỗi, lỗ hổng hay tính năng mới nào đằng sau, nên người dùng không được thấy khác biệt gì.

## Acceptance criteria

- [x] AC1: The lockfile resolves `@tanstack/react-query` to the target version, and the range in `apps/frontend/package.json` starts at that same version. The target version is the one npm's `latest` tag names when the plan answers Q1, and a release after that does not move it · Evidence: the diff against `dev`, and `npm ls @tanstack/react-query @tanstack/query-core` in the container prints 5.108.9 for both
- [x] AC2: `npm ci` in the frontend container exits 0 and prints no peer dependency warning about a `@tanstack` package · Evidence: `docker compose logs` of the `frontend` container since its restart at 07:47 UTC, where `next dev` starts after `npm ci` and no warning names `@tanstack`
- [x] AC3: The `check:` line, the `full suite:` line, and the production build `command:` line of `wiki/operations/commands.md` each exit 0 before handover, and the `ci` workflow passes on the pull request · Evidence: `baozi full-check` passed all three at 2026-12-23T08:06:36Z. The `ci` half is still open, because `ci` runs only on the pull request, see **Open items**
- [x] AC4: With the whole stack running, the home page shows `Schema version:` followed by the version, and the footer shows "Cơ sở dữ liệu: hoạt động" · Evidence: `live/drive.log`, `page.test.tsx::shows the schema version that appInfo returns`
- [x] AC5: With the page open in a visible tab and never reloaded, the footer changes to "Cơ sở dữ liệu: mất kết nối" within 70 seconds of Postgres stopping, and returns to "Cơ sở dữ liệu: hoạt động" within 70 seconds of Postgres accepting connections again · Evidence: `live/drive.log`, 59.8 s and 59.6 s, `database-status-footer.test.tsx::keeps the last status during a check and then follows the database down and up again`
- [x] AC6: With the page open in a visible tab and never reloaded, the footer changes to "Không liên lạc được máy chủ" within 70 seconds of the backend stopping · Evidence: `live/drive.log`, 59.9 s

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 334 pass, 0 fail: backend 295, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- `npm audit signatures`: 642 trên 642 package có chữ ký registry hợp lệ
- Full check chạy lúc 2026-12-23T08:06:36Z, code không đổi từ đó
- Review 1 vòng, không có finding nào

Không thêm test mới, vì chỉ manifest và lockfile thay đổi. Các test sẵn có chạy trên thư viện thật.

## Evidence

Live check do developer chạy bằng `live/drive.mjs`, trong một tab Chrome headless không tải lại, sau khi container đã cài 5.108.9:

| Drive | Kết quả | Giới hạn |
| --- | --- | --- |
| Trang chủ và footer khi cả stack chạy | `Schema version: 1`, footer báo hoạt động sau 0,4 s | 60 s |
| Dừng Postgres | Footer báo mất kết nối sau 59,8 s | 70 s |
| Postgres nhận kết nối lại | Footer báo hoạt động sau 59,6 s | 70 s |
| Dừng backend | Footer báo không liên lạc được máy chủ sau 59,9 s | 70 s |

Các lần kiểm tra cách nhau 60,0 s. Log và ảnh chụp nằm trong `wiki/tasks/2026-12-23-upgrade-react-query/live/`.

## Merge danger

The upgrade is safe if one fact still holds in 5.108.9: the library restarts `refetchInterval` when a result arrives, calls our function with the query, and skips the refetch while the tab is hidden. The footer's 60-second cycle rests on it. The plan listed this fact as `unproven`. The footer's 18 tests and the live drive now pass on 5.108.9.

- `apps/frontend/src/app/database-status-footer.tsx:44-51`: uses `staleTime` and `refetchInterval` as functions, `retry: false`, and `networkMode: "always"`. Checked by `database-status-footer.test.tsx`, and its `Query` type by `tsc`
- `apps/frontend/src/app/page.tsx:37-41`: uses `staleTime: Infinity` and reads only `data`. Checked by `page.test.tsx`, which counts requests on refocus and across two pages
- `apps/frontend/src/app/providers.tsx:7`: a `QueryClient` with the library's defaults, so a changed default would reach it. Checked by both test files and `layout.test.tsx`
- `focusManager` and `onlineManager` in `page.test.tsx:4-8` and `database-status-footer.test.tsx:4`: a renamed export fails the import
- The `ci` workflow and Vercel install from the same lockfile. The workflow checks the first. A Vercel preview, when the pull request gets one, checks the second, but not the footer, because the backend's CORS setting refuses preview addresses

## Handover checklist

- [x] Acceptance criteria: every criterion is met locally, and only the `ci` half of AC3 waits for the pull request
- [x] Lint, type check, tests, build: all pass in the full check of 2026-12-23T08:06:36Z
- [x] Architecture, design system, API contract: the review has no open 🔴 finding
- [x] Tests for new behavior: the change adds no behavior, and the 39 frontend tests pass on the new version
- [x] Secrets: `baozi final-check` found none, and the diff holds no `.env` file
- [x] Documentation: no README, API doc, or ADR names the version of the library

## How to check

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- Compared the published source of `@tanstack/query-core` 5.105.3 and 5.108.9, downloaded with `npm pack` into a temporary folder of the `frontend` container, because the changelog lookup was refused. In 5.108.9, `queryObserver.ts:533-565` still schedules `refetchInterval` with `setInterval` and skips the fetch while the tab is hidden, and the diff does not touch that code. `focusManager.ts`, `onlineManager.ts`, and `timeoutManager.ts` are identical. `retryer.ts` differs only in import order. The changes in `queryObserver.ts` concern `select` and placeholder data, and those in `query.ts` concern garbage collection of a removed query. The app uses neither. This comparison does not replace the changelog the plan names. Undo: nothing to undo, since nothing was installed
- Took the `@tanstack/query-core` changelog from 5.105.3 to 5.108.9 as the developer pasted it into the `/baozi-build` call on 2026-12-23, in place of the refused lookup. No entry breaks or changes `refetchInterval`, `staleTime`, focus, `networkMode`, or a default, so the stop condition of item 1 is not met. The entries concern `useIsFetching`, `useIsMutating`, `useMutationState`, `MutationObserver`, `QueriesObserver`, `setQueryData` types, `partialMatchKey`, placeholder data, `select`, infinite query types, exports, and garbage collection of removed entries. The app calls only `useQuery` and `QueryClient`, with none of those options. The pasted text of two entries, 5.108.7 (#12787) and 5.108.1 (#12636), is cut off at its end. Undo: read the full changelog, and stop if an entry differs
- Wrote `live/drive.mjs`, which drives AC4, AC5, and AC6 in one headless Chrome tab with its own temporary profile. The project has no `verify-` skill, and a background tab of the user's Chrome counts as hidden, which stops the footer's checks. The script stops Postgres and the backend, and starts both again at the end. Undo: delete the file
- Took the developer's own run of `live/drive.mjs` on 2026-12-23, 07:52 to 07:55 UTC, as the drive of item 1, and did not run it again, as the developer asked. `live/drive.log` ends with `RESULT pass`: footer up and `Schema version: 1`, footer down 59.8 s after Postgres stopped, up 59.6 s after it accepted connections, unreachable 59.9 s after the backend stopped, 60.0 s between checks, one tab with one navigation. The `frontend` container had installed 5.108.9 at 07:47 UTC, before the drive. Undo: run the script again

## Wiki updates

None. No wiki page names the version of the library, and `baozi wiki-pointer-check` found no broken pointer.

## Rollback

Two-way. Revert the commit.

- Locally, restart the `frontend` container, so `npm ci` installs 5.105.3 again
- In production, the revert goes through `dev` into `main`, and Vercel deploys it after the merge, as `docs/deploy.md:26` says. Then check the home page and the footer on the production address

No stored data or public contract changes: the query cache lives only in the browser tab's memory.

## Deployment

- Không có biến môi trường mới và không có migration
- Máy local đang chạy cần `docker compose restart frontend`, để `npm ci` cài 5.108.9 vào volume `node_modules`
- Vercel tự cài từ lockfile khi deploy

## After merge

1. Release `dev` lên `main`, vì Vercel chỉ deploy production từ `main`.
2. Sau khi deploy, mở địa chỉ production: trang chủ phải hiện `Schema version:`, footer phải báo cơ sở dữ liệu hoạt động. Giữ tab mở hơn 60 giây và xem có lần kiểm tra thứ hai trong network panel.
3. Nếu trang chủ hoặc footer sai, rollback như trên. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Open items

- Danger: 5.108.9 mới phát hành ngày 2026-12-18, nên lỗi của nó có thể chưa được báo cáo
- Danger: Before rollout, confirm that `ci` passes on the pull request, because AC3 needs it and it has not run
- Danger: Before rollout, name who watches the release and what triggers a rollback, because `wiki/SCOPE.md` has no section on how a release reaches production. `docs/deploy.md:26` gives only the path from `dev` through `main` to Vercel
- Danger: Before rollout, after the Vercel deploy, check the home page and the footer on the production address, because the backend's CORS setting refuses preview addresses
- Danger: `npm audit` báo 14 lỗ hổng, 2 trong số đó là critical, ở `cross-spawn` và `vite`. Không lỗ hổng nào thuộc `@tanstack`, và các dependency khác nằm ngoài phạm vi task này
- Test Result: Nội dung changelog của 5.108.7 (#12787) và 5.108.1 (#12636) bị cắt ở cuối, nên chưa đọc hết. Phần so sánh source không thấy thay đổi ở code hẹn giờ của footer
- Test Result: `live/drive.log` ghi một lỗi 404 khi tải trang mà không ghi địa chỉ, nên chưa rõ nguồn. Repository không có file favicon, và mọi kiểm tra của lần drive vẫn pass

## Cost

Sessions 4 · Turns 5 · Active time 28m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 180 | 414,567 | 6,419,379 | 76,570 |
| `claude-opus-5-6`, subagents | 76 | 348,472 | 1,461,063 | 50,668 |
| Total | 256 | 763,039 | 7,880,442 | 127,238 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Test report](test-report.md)
- [Review](review.md)
