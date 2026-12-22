# Pull request

## Issue

Người mở app không phân biệt được database chết với backend chết. App đã chạy thật. Đây là slice SL2 của spec health-status.

## Solution

Mọi trang giờ có một dòng cuối trang bằng tiếng Việt, cho biết database đang hoạt động, mất kết nối, hay không liên lạc được máy chủ. Một client component trong root layout hỏi `databaseReachable` bằng TanStack Query (đã có sẵn, nên không thêm dependency) và tính khoảng chờ tiếp theo từ thời gian lần check trước, để các check bắt đầu cách nhau 60 giây. Đã bỏ cách tự viết hook với `setTimeout` vì phải làm lại phần timer, ẩn tab và unmount.

Đọc kỹ `apps/frontend/src/app/database-status-footer.tsx`, nhất là `untilNextCheck`, và `apps/frontend/src/app/layout.tsx`.

## Danger

Risk high.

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

Two-way. Revert commit: không đổi data, schema hay public contract.

- Danger: Before rollout, release the backend with `databaseReachable` first, or confirm Render serves it right after the merge, because until then every visitor reads "Không liên lạc được máy chủ"
- Danger: Before rollout, record who watches a release and what triggers a rollback in `wiki/SCOPE.md`, which has no `How a release reaches production, who watches it, and what triggers a rollback` section, with `/baozi-wiki scope`
- Danger: nếu một lần merge đưa cả hai slice lên, frontend có thể chạy trước backend, và mọi người thấy "Không liên lạc được máy chủ" cho tới khi Render deploy xong
- Danger: backend Render đang ngủ sẽ hiện "Không liên lạc được máy chủ" cho tới lần check sau

## Deployment

Không có biến môi trường hay lệnh mới. Backend có `databaseReachable` phải chạy trước frontend, nếu không mọi người thấy "Không liên lạc được máy chủ".

After merge:

- Release backend có `databaseReachable` trước, hoặc xác nhận Render đã phục vụ field này ngay sau khi merge
- Mở app thật và kiểm tra footer ghi "Cơ sở dữ liệu: hoạt động". Nếu Render deploy xong mà không đúng thì revert commit
- Ghi ai theo dõi release và dấu hiệu nào thì rollback vào `wiki/SCOPE.md` bằng `/baozi-wiki scope`

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 152 backend and 39 frontend tests
- lint: pass (`docker compose exec -T backend uv run ruff check && docker compose exec -T backend uv run ruff format --check && docker compose exec -T backend uv run mypy app && docker compose exec -T frontend npm run lint && docker compose exec -T frontend npm run format:check && docker compose exec -T frontend npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- full check reused: run at 2026-12-22T06:32:22Z

Chưa test: footer trên trình duyệt thật, bàn phím, accessibility, quay lại tab ẩn, database hoặc backend dừng, vì dự án không có skill `verify-`.

Live check:

- `databaseReachable` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/databaseReachable-success-1.log`, commit `561bdfb`
- `cors` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/cors-success-1.log`, commit `561bdfb`
- `databaseReachable` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/databaseReachable-failure-1.log`, commit `561bdfb`
- `footer-ssr-home` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/footer-ssr-home-success-1.log`, commit `561bdfb`
- `footer-ssr-unknown-url` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/footer-ssr-unknown-url-success-1.log`, commit `561bdfb`

- Test Result: chưa drive footer trên trình duyệt thật, gồm trang 404, quay lại tab ẩn, dùng bàn phím và kiểm tra accessibility
- Test Result: chưa drive live trường hợp database dừng và backend dừng
- Test Result: dòng "Acceptance criteria" của handover checklist chưa được xác nhận trên trình duyệt
- Test Result: 🟢 `neverAnswer` trong test của footer lặp lại stub của `page.test.tsx`
- Test Result: 🟢 dòng `widgets` trong `wiki/ARCHITECTURE.md` chưa có `database-status`
- Test Result: phần Merge danger (chép từ plan) nói live drive kiểm tra trình duyệt thật, nhưng trình duyệt chưa được drive; trang 404 chỉ được kiểm tra trên HTML do server render
