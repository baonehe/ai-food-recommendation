# feat(frontend): hiện tên món trên tiêu đề tab của trang món

## Issue

Mọi tab của baozi-food đều có tiêu đề "baozi-food", nên người mở nhiều món cùng lúc không phân biệt được tab nào là món nào.

## Solution

Khi trang đang hiện món, nó render `<title>` là "<tên món> · baozi-food". React 19 tự đưa thẻ này vào `<head>` và gỡ ra khi không còn hiện món, nên tab luôn khớp với nội dung trang mà không cần effect hay state mới. Đã bỏ cách ghi `document.title` trong effect, vì phải tự khôi phục tiêu đề ở mọi lối ra.

Cần đọc kỹ dòng `<title>` trong `apps/frontend/src/app/dishes/[id]/page.tsx`: nó dựa vào việc thẻ React gắn sau cùng đứng trước thẻ của root layout.

## Danger

Risk low.

None: the page exports nothing another file imports, and the root layout, its metadata, and the home page are not in the file list. No code or test in `apps/frontend/src` reads the document's title.

One dependent outside our code changes its behavior. The route announcer of Next.js speaks the title to screen readers when it differs from the title at the navigation before. Every title is the same today, so it stays silent. After this change it speaks the dish's title when a person goes Forward to a dish.

Two-way. Revert the commit. No data, schema, or public contract changes.

- Hiện chưa trang nào link tới món. Sau này nếu có link tới một món đã nằm trong cache, tab có thể vẫn ghi "baozi-food", nên task thêm link phải kiểm tra lại trên trình duyệt
- `next` 16.4.4 (đã pin từ trước) có cảnh báo bảo mật mức moderate theo `npm audit`; nâng cấp là việc riêng

## Deployment

None.

After merge:

None.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 384 pass, 0 fail: backend 304, frontend 80
- `python3 tests/test_ci_workflow.py`: 9 pass, 0 fail
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- Review 1 vòng: không có lỗi chặn, 1 gợi ý
- Kiểm tra trên trình duyệt: pass trên `next dev` và trên bản production build ở máy local với API giả, log trong `wiki/tasks/2026-12-25-dish-page-title/live/`

Chưa test hoặc chưa xác minh:

- Live check được ghi là bỏ qua vì project chưa có skill `verify-`; các lượt trình duyệt ở trên nằm ngoài live check
- Không thể bấm Forward ngay sau "Back to home" như plan viết (nút bị mờ), nên đã dùng Back của trình duyệt để quay lại món
- Chưa nghe thử bằng screen reader
- Chưa kiểm tra trên site đã deploy
