# Pull request

## Issue

Người mở địa chỉ của một món không có cách nào về trang chủ, trừ khi tự sửa địa chỉ, vì chưa trang nào có link sang trang khác. Họ cần lối về nhất khi món không tồn tại hoặc không tải được.

## Solution

Trang `/dishes/[id]` có thêm một link "Back to home" tới `/`, đứng trước nội dung ở mọi trạng thái và nằm ngoài status lẫn alert. Link dùng `next/link`, có sẵn trong `next`, nên không thêm package. Cách đặt link trong một layout riêng đã bị bỏ, vì nó cần thêm hai file ngoài phạm vi.

Link này là lần chuyển trang phía client đầu tiên của app, nên cache của TanStack Query sống qua các trang. Vì vậy review yêu cầu đổi thêm cách trang hỏi lại API:

```text
kết quả đang có trong cache     khi quay lại trang        khi quay lại tab
  món đã hiện                   không hỏi lại             không hỏi lại
  lỗi, hoặc món không tồn tại   "Loading…", hỏi lại       giữ alert, hỏi lại
```

Cần đọc kỹ `staleTime` và `askingAgain` trong `apps/frontend/src/app/dishes/[id]/page.tsx`. Bốn `return` cũ chuyển nguyên vẹn vào component `Content`.

## Danger

Risk low.

None: the change adds markup to a page whose only export is its default component, which no file imports but its test. No shared function, type, wire format, or config default changes, and `apps/frontend/src/app/layout.tsx` wraps the page as before.

The plan predates the fix rounds. They also changed when this page asks the API again, and nothing outside the page.

Two-way. Revert the pull request: no data, schema, or API changes, and no other page depends on the link.

Các mục còn mở:

- Trang chủ vẫn giữ lỗi cũ trong cache. Ai mở trang chủ qua link lúc API đang lỗi, rời đi rồi quay lại trong vòng 5 phút, sẽ còn thấy lỗi đó cho tới khi tải lại trang. Chủ dự án đã chọn để M6 sửa
- Ở bản production, `next/link` tải trước trang chủ khi link hiện trên màn hình, nên mỗi lượt xem một món thêm một request tới frontend

## Deployment

Không cần làm gì thêm. Thay đổi này không có biến môi trường mới, migration hay package mới.

After merge:

None.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 363 pass, 0 fail: backend 295, frontend 68. Số đếm lấy từ lần chạy riêng từng nửa của lệnh này lúc bàn giao
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-24T03:05:19Z, code không đổi từ đó
- Review 4 vòng, 3 vòng sửa: 🔴 0, 🟡 3 đã sửa cả 3, 🟢 0

Live check trên stack local. Developer chạy `live/drive.mjs` bằng Chrome headless với profile tạm, sau lần sửa code cuối cùng. Một agent không viết code đã đối chiếu 5 log và 11 ảnh chụp, và không tự chạy trình duyệt.

| Drive | Kết quả | Bằng chứng |
| --- | --- | --- |
| Bấm chuột vào link ở trang một món | Pass, trang chủ mở ở `/` | `live/click.log` |
| Tab tới link, Tab ra khỏi link, Enter | Pass, có viền focus, trang chủ mở ở `/` | `live/keyboard.log` |
| Request đang chờ | Pass, link đứng trước "Loading…" và ở lại khi món hiện ra | `live/loading.log` |
| Id `990099` không có món, và id `abc` | Pass, link rồi "This dish does not exist." | `live/missing.log` |
| Request của món bị từ chối kết nối | Pass, link rồi "Something went wrong. Try again in a moment." | `live/network.log` |

Các trạng thái có ảnh ở 375 và 1280 pixel, và không trạng thái nào cuộn ngang. Các đường dẫn `live/` nằm trong `wiki/tasks/2026-12-24-dish-back-home-link/`.

Chưa test hoặc chưa xác minh:

- Not verified: việc hỏi lại API khi quay lại trang một món sau khi lỗi, trên trình duyệt. Chỉ `page.test.tsx` che
- Not verified: alert ở lại khi quay lại tab, trên trình duyệt. Chỉ `page.test.tsx` che
- Not verified: console của trình duyệt, vì `live/drive.mjs` không đọc nó
- Not verified: AC4 trên trình duyệt khi database dừng, khi hết giờ chờ, khi trả lời không có món, và khi level nằm ngoài 0 đến 3
- Not verified: C5, chữ "Loading…" và các câu báo lỗi được đọc lên như trước, cần công nghệ hỗ trợ để xác nhận
- Not verified: kiểm tra accessibility tự động, vì `wiki/CONVENTIONS.md` chưa ghi công cụ nào
- Not verified: bàn phím khi đang tải hoặc khi có alert, và link trên bản production
- Ảnh chụp có huy hiệu "1 Insight" của Next.js ở chế độ dev, như ở task `dish-page`. Chưa ai mở ra xem nguyên nhân
