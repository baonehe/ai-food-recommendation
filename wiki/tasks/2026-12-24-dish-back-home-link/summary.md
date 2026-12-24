# Summary of dish-back-home-link

> [!NOTE] Draft
> Created `2026-12-24` · Updated `2026-12-24` · Kind `feature` · Risk `low`

## What changed

Trang `/dishes/[id]` có thêm một link "Back to home" tới `/`, đứng trước nội dung ở mọi trạng thái và nằm ngoài status lẫn alert. Link dùng `next/link`, có sẵn trong `next`, nên không thêm package. Cách đặt link trong một layout riêng đã bị bỏ, vì nó cần thêm hai file ngoài phạm vi.

Link này là lần chuyển trang phía client đầu tiên của app, nên cache của TanStack Query sống qua các trang. Vì vậy review yêu cầu đổi thêm cách trang hỏi lại API:

```text
kết quả đang có trong cache     khi quay lại trang        khi quay lại tab
  món đã hiện                   không hỏi lại             không hỏi lại
  lỗi, hoặc món không tồn tại   "Loading…", hỏi lại       giữ alert, hỏi lại
```

Cần đọc kỹ `staleTime` và `askingAgain` trong `apps/frontend/src/app/dishes/[id]/page.tsx`. Bốn `return` cũ chuyển nguyên vẹn vào component `Content`.

## Why

Người mở địa chỉ của một món không có cách nào về trang chủ, trừ khi tự sửa địa chỉ, vì chưa trang nào có link sang trang khác. Họ cần lối về nhất khi món không tồn tại hoặc không tải được.

## Acceptance criteria

- [x] AC1: For an existing dish, the content of the dish page holds exactly one link named "Back to home" whose address is `/`. The link comes before the dish's name and its spice level line, which stay as before · Evidence: `page.test.tsx::shows one Back to home link to the home page beside the dish`, `live/click.log`
- [x] AC2: Following the link from the dish page opens the home page, at the address `/`, checked by hand in a browser against the local stack · Evidence: `live/click.log` with a mouse click, `live/keyboard.log` with Enter. A script drove the browser, see **Evidence**
- [x] AC3: While the answer is pending, the content of the dish page holds the same single link, before a status whose whole text is still "Loading…" · Evidence: `page.test.tsx::shows the Back to home link outside the status while the request is pending`, `live/loading.log`
- [x] AC4: When the dish does not exist, when the API refuses the id, and for every failure, the content of the dish page holds the same single link, then the same alert text as before, and nothing else: no raw error text, no dish name, and no spice level. The alert holds only its text, not the link · Evidence: `page.test.tsx::shows the missing-dish text when no dish has the id`, `::shows the missing-dish text when the API refuses the id`, `::shows an alert and no dish when the request fails with %s`, `::shows the generic text when no answer comes back for an invalid id`, `::shows an alert and no dish when the reply holds %s`, `live/missing.log`, `live/network.log`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 363 pass, 0 fail: backend 295, frontend 68. Số đếm lấy từ lần chạy riêng từng nửa của lệnh này lúc bàn giao
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-24T03:05:19Z, code không đổi từ đó
- Review 4 vòng, 3 vòng sửa: 🔴 0, 🟡 3 đã sửa cả 3, 🟢 0

Những gì chưa test nằm trong **Open items**.

## Evidence

Live check trên stack local. Developer chạy `live/drive.mjs` bằng Chrome headless với profile tạm, sau lần sửa code cuối cùng. Một agent không viết code đã đối chiếu 5 log và 11 ảnh chụp, và không tự chạy trình duyệt.

| Drive | Kết quả | Bằng chứng |
| --- | --- | --- |
| Bấm chuột vào link ở trang một món | Pass, trang chủ mở ở `/` | `live/click.log` |
| Tab tới link, Tab ra khỏi link, Enter | Pass, có viền focus, trang chủ mở ở `/` | `live/keyboard.log` |
| Request đang chờ | Pass, link đứng trước "Loading…" và ở lại khi món hiện ra | `live/loading.log` |
| Id `990099` không có món, và id `abc` | Pass, link rồi "This dish does not exist." | `live/missing.log` |
| Request của món bị từ chối kết nối | Pass, link rồi "Something went wrong. Try again in a moment." | `live/network.log` |

Các trạng thái có ảnh ở 375 và 1280 pixel, và không trạng thái nào cuộn ngang. Các đường dẫn `live/` nằm trong `wiki/tasks/2026-12-24-dish-back-home-link/`.

## Merge danger

None: the change adds markup to a page whose only export is its default component, which no file imports but its test. No shared function, type, wire format, or config default changes, and `apps/frontend/src/app/layout.tsx` wraps the page as before.

The plan predates the fix rounds. They also changed when this page asks the API again, and nothing outside the page.

## How to check

- Low risk: read **What changed** and **Evidence**.

## Decisions made without asking

- The trusted autonomy level approved the plan without asking, because the plan is small. To undo it, set the plan back to Draft and run `/baozi-plan`.
- The browser run of item 1 uses `live/drive.mjs`, a script that starts `google-chrome --headless` with a temporary profile, as the project owner asked. The local database holds no dish, so the script inserts one restaurant (id 990001, code `tmp-dish-back-home-link`) and one dish (id 990010) and deletes both when it ends. To undo it, delete the `live/` folder.
- Item 1's test also checks the whole text of the page, "Back to home", the name, then the spice level line, so it fails when the link moves after the heading. To undo it, remove that one assertion.
- Item 2 was built while item 1 waited for its browser run, because the stop gate asked for every item that can be finished. Item 1 stays unticked until the run passes.
- The four returns moved into a `Content` component in the same file, so `Page` renders the link once before it. To undo it, inline `Content` back into `Page`.
- `expectOnlyAlert` and the pending test compare the whole `textContent` of the alert and the status with `toBe`, because `toHaveTextContent` matches a substring and would pass with the link inside either. To undo it, restore `toHaveTextContent`.
- The developer ran all five groups of `live/drive.mjs` and said not to run it again, so this session did not run the retry. It read the five logs, each ending `RESULT pass` at 02:32 UTC, after the page edit, and took them as the browser run of item 1. To undo it, run the script again for each group.
- The owner answered Q1 of fix round 1: fix the cached failure on the dish page now, test first, and leave the home page to M6. `staleTime` keeps a shown dish forever and marks every other result stale, so a reply with a null dish asks again too, which the review's fix did not name. To undo it, restore `staleTime: Infinity`.
- Fix rounds 2 and 3 follow from Q1. The page shows "Loading…" only for the request a mount starts over a cached result that is not a dish. A request the tab starts on coming back into view keeps the alert on screen. To undo it, drop `isFetching` and `isFetchedAfterMount` from the page.

The developer ran the script again after the fix rounds, at 03:03 UTC, and those logs replaced the ones of 02:32 UTC.

## Wiki updates

None. `baozi wiki-pointer-check` found no broken pointer, and no wiki page contradicts the change.

## Rollback

Two-way. Revert the pull request: no data, schema, or API changes, and no other page depends on the link.

## Deployment

Không cần làm gì thêm. Thay đổi này không có biến môi trường mới, migration hay package mới.

## After merge

None.

## Open items

- Danger: Trang chủ vẫn giữ lỗi cũ trong cache. Ai mở trang chủ qua link lúc API đang lỗi, rời đi rồi quay lại trong vòng 5 phút, sẽ còn thấy lỗi đó cho tới khi tải lại trang. Chủ dự án đã chọn để M6 sửa
- Danger: Ở bản production, `next/link` tải trước trang chủ khi link hiện trên màn hình, nên mỗi lượt xem một món thêm một request tới frontend
- Test Result: Not verified: việc hỏi lại API khi quay lại trang một món sau khi lỗi, trên trình duyệt. Chỉ `page.test.tsx` che
- Test Result: Not verified: alert ở lại khi quay lại tab, trên trình duyệt. Chỉ `page.test.tsx` che
- Test Result: Not verified: console của trình duyệt, vì `live/drive.mjs` không đọc nó
- Test Result: Not verified: AC4 trên trình duyệt khi database dừng, khi hết giờ chờ, khi trả lời không có món, và khi level nằm ngoài 0 đến 3
- Test Result: Not verified: C5, chữ "Loading…" và các câu báo lỗi được đọc lên như trước, cần công nghệ hỗ trợ để xác nhận
- Test Result: Not verified: kiểm tra accessibility tự động, vì `wiki/CONVENTIONS.md` chưa ghi công cụ nào
- Test Result: Not verified: bàn phím khi đang tải hoặc khi có alert, và link trên bản production
- Test Result: Ảnh chụp có huy hiệu "1 Insight" của Next.js ở chế độ dev, như ở task `dish-page`. Chưa ai mở ra xem nguyên nhân

## Cost

Sessions 3 · Turns 4 · Active time 41m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-fable-5-2` | 184 | 306,144 | 8,022,517 | 53,590 |
| `claude-opus-5-6` | 26 | 128,386 | 927,479 | 11,289 |
| `claude-fable-5-2`, subagents | 155 | 391,553 | 3,128,408 | 76,232 |
| `claude-opus-5-6`, subagents | 9 | 74,235 | 189,717 | 7,577 |
| Total | 374 | 900,318 | 12,268,121 | 148,688 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Test report](test-report.md)
- [Review](review.md)
