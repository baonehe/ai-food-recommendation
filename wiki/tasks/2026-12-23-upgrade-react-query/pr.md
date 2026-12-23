# Pull request

## Issue

Đây là bảo trì định kỳ do project owner yêu cầu: thư viện lấy dữ liệu của frontend chưa ở bản mới nhất. Không có lỗi, lỗ hổng hay tính năng mới nào đằng sau, nên người dùng không được thấy khác biệt gì.

## Solution

`@tanstack/react-query` và `@tanstack/query-core` chuyển từ 5.105.3 lên 5.108.9, bản mà tag `latest` của npm chỉ tới ngày 2026-12-23. Lệnh `npm install --package-lock-only @tanstack/react-query@5.108.9` ghi đúng phiên bản đó vào manifest và lockfile, không package nào khác đổi phiên bản. Cách dùng `npm update` đã bị bỏ, vì nó giữ khoảng phiên bản cũ và có thể lấy một bản mới hơn.

Không file source hay test nào thay đổi.

Cần đọc kỹ `apps/frontend/package-lock.json`: chỉ khoảng phiên bản và hai mục `@tanstack` thay đổi, `resolved` vẫn trỏ về `registry.npmjs.org`, và không mục nào có `hasInstallScript`.

## Danger

Risk high.

The upgrade is safe if one fact still holds in 5.108.9: the library restarts `refetchInterval` when a result arrives, calls our function with the query, and skips the refetch while the tab is hidden. The footer's 60-second cycle rests on it. The plan listed this fact as `unproven`. The footer's 18 tests and the live drive now pass on 5.108.9.

- `apps/frontend/src/app/database-status-footer.tsx:44-51`: uses `staleTime` and `refetchInterval` as functions, `retry: false`, and `networkMode: "always"`. Checked by `database-status-footer.test.tsx`, and its `Query` type by `tsc`
- `apps/frontend/src/app/page.tsx:37-41`: uses `staleTime: Infinity` and reads only `data`. Checked by `page.test.tsx`, which counts requests on refocus and across two pages
- `apps/frontend/src/app/providers.tsx:7`: a `QueryClient` with the library's defaults, so a changed default would reach it. Checked by both test files and `layout.test.tsx`
- `focusManager` and `onlineManager` in `page.test.tsx:4-8` and `database-status-footer.test.tsx:4`: a renamed export fails the import
- The `ci` workflow and Vercel install from the same lockfile. The workflow checks the first. A Vercel preview, when the pull request gets one, checks the second, but not the footer, because the backend's CORS setting refuses preview addresses

Two-way. Revert the commit.

- Locally, restart the `frontend` container, so `npm ci` installs 5.105.3 again
- In production, the revert goes through `dev` into `main`, and Vercel deploys it after the merge, as `docs/deploy.md:26` says. Then check the home page and the footer on the production address

No stored data or public contract changes: the query cache lives only in the browser tab's memory.

Các mục còn mở:

- 5.108.9 mới phát hành ngày 2026-12-18, nên lỗi của nó có thể chưa được báo cáo
- Before rollout, confirm that `ci` passes on the pull request, because AC3 needs it and it has not run
- Before rollout, name who watches the release and what triggers a rollback, because `wiki/SCOPE.md` has no section on how a release reaches production. `docs/deploy.md:26` gives only the path from `dev` through `main` to Vercel
- Before rollout, after the Vercel deploy, check the home page and the footer on the production address, because the backend's CORS setting refuses preview addresses
- `npm audit` báo 14 lỗ hổng, 2 trong số đó là critical, ở `cross-spawn` và `vite`. Không lỗ hổng nào thuộc `@tanstack`, và các dependency khác nằm ngoài phạm vi task này

## Deployment

- Không có biến môi trường mới và không có migration
- Máy local đang chạy cần `docker compose restart frontend`, để `npm ci` cài 5.108.9 vào volume `node_modules`
- Vercel tự cài từ lockfile khi deploy

After merge:

1. Release `dev` lên `main`, vì Vercel chỉ deploy production từ `main`.
2. Sau khi deploy, mở địa chỉ production: trang chủ phải hiện `Schema version:`, footer phải báo cơ sở dữ liệu hoạt động. Giữ tab mở hơn 60 giây và xem có lần kiểm tra thứ hai trong network panel.
3. Nếu trang chủ hoặc footer sai, rollback như trên. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 334 pass, 0 fail: backend 295, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- `npm audit signatures`: 642 trên 642 package có chữ ký registry hợp lệ
- Full check chạy lúc 2026-12-23T08:06:36Z, code không đổi từ đó
- Review 1 vòng, không có finding nào

Không thêm test mới, vì chỉ manifest và lockfile thay đổi. Các test sẵn có chạy trên thư viện thật.

Live check do developer chạy bằng `live/drive.mjs`, trong một tab Chrome headless không tải lại, sau khi container đã cài 5.108.9:

| Drive | Kết quả | Giới hạn |
| --- | --- | --- |
| Trang chủ và footer khi cả stack chạy | `Schema version: 1`, footer báo hoạt động sau 0,4 s | 60 s |
| Dừng Postgres | Footer báo mất kết nối sau 59,8 s | 70 s |
| Postgres nhận kết nối lại | Footer báo hoạt động sau 59,6 s | 70 s |
| Dừng backend | Footer báo không liên lạc được máy chủ sau 59,9 s | 70 s |

Các lần kiểm tra cách nhau 60,0 s. Log và ảnh chụp nằm trong `wiki/tasks/2026-12-23-upgrade-react-query/live/`.

Chưa test hoặc chưa xác minh:

- Nội dung changelog của 5.108.7 (#12787) và 5.108.1 (#12636) bị cắt ở cuối, nên chưa đọc hết. Phần so sánh source không thấy thay đổi ở code hẹn giờ của footer
- `live/drive.log` ghi một lỗi 404 khi tải trang mà không ghi địa chỉ, nên chưa rõ nguồn. Repository không có file favicon, và mọi kiểm tra của lần drive vẫn pass
