# feat(frontend): thử lại ngay trên trang khi tải món bị lỗi

## Issue

Khi tải món bị lỗi, trang món báo "Try again in a moment." nhưng không có gì để bấm, nên người dùng phải tải lại cả trang mới thử lại được.

## Solution

Hai câu lỗi tải món giờ có thêm nút "Try again". Nút gọi `refetch({ cancelRefetch: false })` của React Query, nên bấm lúc đang có request thì dùng chung request đó, không gửi thêm. Trong lúc chờ, câu lỗi vẫn hiện và nút ghi "Trying…".

Trang giữ một trạng thái nhỏ cho việc thử lại. Đã bỏ cách dựa vào `isFetching`, vì nó không phân biệt được lần người dùng bấm với lần trang tự tải khi người dùng quay về tab.

Cần đọc kỹ trong `apps/frontend/src/app/dishes/[id]/page.tsx`:

- `key={id}` của `Dish`: giữ cho lần thử lại của món này không lẫn sang món khác
- `RetryButton` và `takeLostFocus`: chuyển focus bàn phím sang kết quả khi nút biến mất

## Danger

Risk low.

None: only `page.test.tsx` imports the page, and the shared `error-messages.ts` and `graphql-client.ts` are not in the file list. The live drives under `wiki/tasks/` are records of earlier tasks, and no check runs them.

Two-way. Revert the commit. No data, schema, or public contract changes.

- Trình đọc màn hình có thể đọc thêm "Try again" cạnh câu lỗi sau mỗi lần thử thất bại, vì nút nằm trong vùng `status`. Plan đã chấp nhận điều này
- Sau khi thử lại mà món không tồn tại, focus nằm ở câu "This dish does not exist.". Nếu người dùng rời tab rồi quay lại và trang nhận kết quả khác, câu đó biến mất và focus mất theo. Plan đã chấp nhận điều này

## Deployment

None.

After merge:

None.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 406 pass, 0 fail: backend 304, frontend 102
- `python3 tests/test_ci_workflow.py`: 26 pass, 0 fail
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- Review 1 vòng: không có lỗi nào
- Kiểm tra trên trình duyệt với phím Tab, Enter và Space thật: pass trên `next dev`, cả lượt thử lại thành công lẫn thất bại. Log và ảnh chụp trong `wiki/tasks/2026-12-30-dish-page-retry/live/`. Lỗi và kết quả tải món được giả lập ngay trong trình duyệt

Chưa test hoặc chưa xác minh:

- Chưa nghe thử bằng trình đọc màn hình, nên chưa biết nó đọc "Trying…" và mỗi câu lỗi mới ra sao
- Chưa chạy công cụ kiểm tra accessibility tự động, vì `wiki/CONVENTIONS.md` không ghi công cụ nào
- Chưa mở production build trong trình duyệt, chỉ mới build thành công
- Công cụ dev của Next.js hiện nhãn "1 Insight" trong cả hai ảnh chụp. Chưa ai mở ra xem, nên chưa biết nó báo gì và có từ trước thay đổi này hay không
