# Pull request

## Issue

Hệ thống đã lưu độ cay của từng món, nhưng chưa ai xem được trên trình duyệt. Người mở địa chỉ của một món cần thấy tên và độ cay bằng chữ, và cần được báo rõ khi món đó không hiện được.

## Solution

Trang công khai mới `/dishes/[id]` hiện tên món và độ cay bằng chữ. Trang là client component, gọi field `dish` có sẵn của API qua TanStack Query và hàm `request`, giống trang chủ. Cách render trên server đã bị bỏ, vì nó cần thêm một địa chỉ API mà container frontend gọi tới được. Đổi lại, món không tồn tại vẫn trả HTTP 200.

```text
kết quả của query Dish
  chưa có                                    → "Loading…"                 role=status
  có tên và level 0 đến 3                    → <h1 lang="vi"> và "Spice level: …"
  NOT_FOUND, BAD_REQUEST                     → "This dish does not exist." role=alert
  mã khác, dish null, level ngoài 0 đến 3    → messageFor(code)           role=alert
```

Các câu báo lỗi của trang chủ chuyển sang `src/lib/error-messages.ts` để hai trang dùng chung, nội dung không đổi.

Cần đọc kỹ `apps/frontend/src/app/dishes/[id]/page.tsx`, nhất là `toState`, và `apps/frontend/src/lib/error-messages.ts`. Hai file trong `src/gql/` do codegen sinh ra.

## Danger

Risk high (raised from medium by api, security).

The change is safe because `messageFor` returns the texts the home page shows today. Unproven until item 2 runs its test of the exact texts.

- `apps/frontend/src/app/page.tsx`: the only user of `ERROR_MESSAGES` and `FALLBACK_MESSAGE`, which are not exported. Read, and its tests stay unchanged
- `apps/frontend/src/app/layout.tsx`: wraps the new page in `Providers` and the footer with no change. Read
- `apps/frontend/src/app/database-status-footer.tsx`: uses `request` and the generated types, not the error texts. Codegen only adds exports to those types. Read
- `tests/test_ci_workflow.py`: its present cases read the "GraphQL contract" section of `docs/technical-design.md`, and item 3 changes only the "Frontend" section. Read

Item 2 has since run that test, `error-messages.test.ts::returns the exact text for %s`, and it passes.

Two-way. Revert the pull request: no data, schema, or API changes, and no other page links to this one.

Các mục còn mở:

- Lỗi ở lại trên trang cho tới khi tải lại. Backend trên gói free của Render ngủ khi không có ai dùng, nên lượt xem đầu tiên sau đó có thể hết 10 giây chờ và thấy lỗi này. Trang chủ hiện cũng vậy, và M6 sửa cả hai
- M3 đặt `dish` sau token, còn trang này không gửi token. Nếu M3 không sửa trang, mọi người xem sẽ thấy "Something went wrong" cho tới M6. Dòng M3 của `docs/roadmap.md` đã ghi việc này
- API cũng trả `BAD_REQUEST` cho query mà schema từ chối, nên một backend chưa có field `dish` sẽ khiến trang báo món không tồn tại. `origin/main` đã có field này
- Ai biết id đều xem được một món đã bị lần import gần nhất ẩn đi, vì API trả món đó như mọi món khác

## Deployment

Không cần làm gì thêm. Thay đổi này không có biến môi trường mới, migration hay package mới.

After merge:

None.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 355 pass, 0 fail: backend 295, frontend 60
- `python3 tests/test_ci_workflow.py`: 9 pass, 0 fail ở bước test. Lệnh này chạy riêng, vì lệnh full suite không gồm nó. Lần bàn giao thứ hai không chạy lại nó, và nội dung `docs/` cùng `tests/` không đổi từ cây `fb2f4cc` mà review đã đọc
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lại lúc 2026-12-23T09:08:29Z trên commit `ff4aeca`, code không đổi từ đó
- Review 1 vòng: 🔴 0, 🟡 0, 🟢 1

Chưa kiểm tra riêng độ lệch của codegen. `ci` chạy bước đó trên pull request.

Live check trên stack local. Developer chạy `live/drive.mjs` bằng Chrome headless với profile tạm, ở bề rộng 375 và 1280 pixel. Một agent không viết code đã đối chiếu log và 7 ảnh chụp, rồi gọi API trực tiếp:

| Drive | Kết quả | Bằng chứng |
| --- | --- | --- |
| Bốn món có level 0 đến 3 | Đúng tên, đúng chữ, HTML trong tên hiện thành chữ | `live/levels.log` |
| Request đang chờ | "Loading…", rồi món hiện ra khi có trả lời | `live/loading.log` |
| Id `990099`, `abc`, `0`, `05`, `9223372036854775808` | "This dish does not exist." | `live/missing.log` |
| Không có mạng | "Something went wrong. Try again in a moment." | `live/network.log` |
| Dừng Postgres | "The database is unavailable. Try again in a moment." | `live/database.log` |
| API với id `990099`, gọi lại trên commit `ff4aeca` | `NOT_FOUND` | `live/graphql-dish-not-found-failure-3.log` |
| API với id `abc`, gọi lại trên commit `ff4aeca` | `BAD_REQUEST` | `live/graphql-dish-bad-request-failure-3.log` |
| HTML server trả về cho `/dishes/990099`, trên commit `ff4aeca` | HTTP 200, "Loading…" với `role=status` | `live/dish-page-served-success-1.log` |

Hai lần gọi API đầu tiên không nhận được trả lời, vì dùng cổng 8000 trên máy host, nơi không có gì lắng nghe. Các lần sau chạy bên trong container.

Năm drive trên trình duyệt có trước commit `ff4aeca` và không chạy lại, theo yêu cầu của chủ dự án. Nội dung `apps/`, `docs/` và `tests/` của commit đó giống hệt cây `fb2f4cc` mà review đã đọc.

Các đường dẫn `live/` nằm trong `wiki/tasks/2026-12-23-dish-page/`.

Chưa test hoặc chưa xác minh:

- Not verified: AC2, chữ "Loading…" được đọc lên như một status, cần công nghệ hỗ trợ để xác nhận
- Not verified: AC3, hai câu báo lỗi được đọc lên như một alert, cần công nghệ hỗ trợ để xác nhận
- Not verified: AC4, câu báo món không tồn tại được đọc lên như một alert, cần công nghệ hỗ trợ để xác nhận
- Not verified: AC5, câu đó được đọc lên như một alert khi id không hợp lệ, cần công nghệ hỗ trợ để xác nhận
- Not verified: kiểm tra accessibility tự động, vì `wiki/CONVENTIONS.md` chưa ghi công cụ nào
- Not verified: console của trình duyệt, vì `live/drive.mjs` không đọc nó
- Not verified: trang trên trình duyệt ở đúng commit `ff4aeca`, vì `live/drive.mjs` không chạy lại sau commit này
- Not verified: AC3 trên trình duyệt khi trả lời không có món, khi level nằm ngoài 0 đến 3, hoặc khi hết giờ chờ. Unit test che hai trường hợp đầu ở trang này
- Ảnh chụp có huy hiệu "1 Insight" của Next.js ở chế độ dev, chưa ai mở ra xem. Nó có thể báo phiên bản Next.js có lỗ hổng đã biết, nên cần mở ra trước khi release
- Gợi ý 🟢 còn mở của review: `respondWith` trong `apps/frontend/src/app/dishes/[id]/page.test.tsx:26-32` lặp lại helper của `apps/frontend/src/app/page.test.tsx:35-41`. Nên tách ra khi có test thứ ba cần tới
