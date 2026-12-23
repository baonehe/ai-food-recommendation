# Summary of dish-page

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Kind `feature` · Risk `medium`

## What changed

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

## Why

Hệ thống đã lưu độ cay của từng món, nhưng chưa ai xem được trên trình duyệt. Người mở địa chỉ của một món cần thấy tên và độ cay bằng chữ, và cần được báo rõ khi món đó không hiện được.

## Acceptance criteria

- [x] AC1: For an existing dish, the page shows its name and one line that reads "Spice level: not spicy", "Spice level: mild", "Spice level: medium", or "Spice level: very spicy" for the levels 0, 1, 2, and 3 · Evidence: `page.test.tsx::shows the name and the spice level in words for level %i`, `live/levels.log`
- [x] AC2: While the answer is pending, the page shows "Loading…", announced to a screen reader as a status · Evidence: `page.test.tsx::announces Loading… as a status while the request is pending`, `live/loading.log`. Both check the `status` role, and no screen reader was run, see **Open items**
- [x] AC3: When the database cannot be reached, the page shows "The database is unavailable. Try again in a moment." For any other failure, including no network and a reply that holds no dish or a level outside 0 to 3, it shows "Something went wrong. Try again in a moment." Both are announced as an alert, with no raw error text, dish name, or spice level · Evidence: `page.test.tsx::shows an alert and no dish when the request fails with %s`, `::shows an alert and no dish when the reply holds %s`, `live/database.log`, `live/network.log`. They check the `alert` role, see **Open items**
- [x] AC4: For a valid id that no dish has, the page shows the text the project owner gives for Q1, announced as an alert, and shows neither text of AC3, no dish name, and no spice level · Evidence: `page.test.tsx::shows the missing-dish text when no dish has the id`, `live/missing.log`. They check the `alert` role, see **Open items**
- [x] AC5: For an id the API refuses as invalid, such as "abc", "0", "05", or "9223372036854775808", the page shows the same text as AC4. When no answer comes back, AC3 applies whatever the id is · Evidence: `page.test.tsx::shows the missing-dish text when the API refuses the id`, `::shows the generic text when no answer comes back for an invalid id`, `live/missing.log`, `live/network.log`
- [x] AC6: The home page shows the same texts as before while it loads, when it succeeds, and for every error code · Evidence: `error-messages.test.ts::returns the exact text for %s`, and the 15 tests of the unchanged `apps/frontend/src/app/page.test.tsx`
- [x] AC7: The route table of `docs/technical-design.md`, and the folder tree and the R2 move table of `docs/architecture/frontend.md`, hold the new page. `docs/architecture/frontend.md` names the file that holds the error texts · Evidence: `tests/test_ci_workflow.py::DishPageDocsTest.test_the_documents_hold_the_dish_page`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 355 pass, 0 fail: backend 295, frontend 60
- `python3 tests/test_ci_workflow.py`: 9 pass, 0 fail ở bước test. Lệnh này chạy riêng, vì lệnh full suite không gồm nó. Lần bàn giao thứ hai không chạy lại nó, và nội dung `docs/` cùng `tests/` không đổi từ cây `fb2f4cc` mà review đã đọc
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lại lúc 2026-12-23T09:08:29Z trên commit `ff4aeca`, code không đổi từ đó
- Review 1 vòng: 🔴 0, 🟡 0, 🟢 1

Chưa kiểm tra riêng độ lệch của codegen. `ci` chạy bước đó trên pull request.

## Evidence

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

## Merge danger

The change is safe because `messageFor` returns the texts the home page shows today. Unproven until item 2 runs its test of the exact texts.

- `apps/frontend/src/app/page.tsx`: the only user of `ERROR_MESSAGES` and `FALLBACK_MESSAGE`, which are not exported. Read, and its tests stay unchanged
- `apps/frontend/src/app/layout.tsx`: wraps the new page in `Providers` and the footer with no change. Read
- `apps/frontend/src/app/database-status-footer.tsx`: uses `request` and the generated types, not the error texts. Codegen only adds exports to those types. Read
- `tests/test_ci_workflow.py`: its present cases read the "GraphQL contract" section of `docs/technical-design.md`, and item 3 changes only the "Frontend" section. Read

Item 2 has since run that test, `error-messages.test.ts::returns the exact text for %s`, and it passes.

## Handover checklist

- [x] Acceptance criteria: AC1 to AC7 have evidence above. What a screen reader announces is not verified, see **Open items**
- [x] Lint, type check, tests, build: all pass in the full check of 2026-12-23T09:08:29Z
- [x] Architecture, design system, API contract: the review has no open 🔴 finding
- [x] Tests for new behavior: each state of the page has at least one test
- [x] Secrets: `baozi final-check` found none, and the diff holds no `.env` file
- [x] Documentation: `docs/technical-design.md`, `docs/architecture/README.md`, `docs/architecture/frontend.md`, and `docs/roadmap.md` hold the page

## How to check

- High risk (raised from medium by api, security): read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- Item 1 reads the id with `use(params)`, as the documentation of the installed Next.js 16.4.4 shows for a client page: https://nextjs.org/docs/app/api-reference/file-conventions/dynamic-routes. To undo it, read the id with `useParams`.
- The local database holds no dish, so the browser run of item 1 needs temporary rows. One restaurant (id 990001, code `tmp-dish-page`) and four dishes (ids 990010 to 990013, levels 0 to 3) were inserted with fixed ids and deleted when the browser was refused. The retry must insert them again and delete them after the run.
- Items 2 and 3 were built while item 1 waits for its browser run, because neither needs a browser. Item 1 stays unticked. To undo it, revert the files of items 2 and 3.
- The R2 move table names the target slice `_pages/dish`, with `DishPage.tsx`. To undo it, rename the slice in `docs/architecture/frontend.md`.
- The debt row in `docs/architecture/README.md` also names `apps/frontend/src/lib/error-messages.ts`, because the English error texts live there now.
- Q1 is answered by the project owner on 2026-12-23, in the arguments of `/baozi-build`: the text is "This dish does not exist." Item 4 uses it word for word.
- The project owner refused `browser-use` and the developer's Chrome on 2026-12-23, and asked for a script that starts `google-chrome --headless` with a temporary profile. `live/drive.mjs` is that script. The owner approved temporary rows in the local database if they are deleted afterwards, and the script deletes them.
- The `retry:` line of item 1 is cleared without a run by this session. The developer ran `live/drive.mjs` for all five groups on 2026-12-23 and asked that it not run again. The five logs in `live/` end with `RESULT pass`, and `levels.log` shows the four names and levels and the temporary rows deleted. To undo it, untick item 1 and run the script again.

## Wiki updates

Two patches, both deferred to `/baozi-wiki`. `baozi wiki-pointer-check` found no broken pointer.

1. `wiki/ARCHITECTURE.md:51`, because `docs/architecture/frontend.md` now lists the slice `dish`. Replace "One slice per screen: login, signup, onboarding, chat, profile, history" with "One slice per screen: login, signup, onboarding, chat, profile, history, dish".
2. `wiki/specs/dish-spice-level.md:96`, because a screen now shows the spice level. Replace "None: the feature is backend only, and no screen shows the spice level yet." with "None in this feature, which is backend only. The page `/dishes/[id]` of the task `2026-12-23-dish-page` shows the spice level."

## Rollback

Two-way. Revert the pull request: no data, schema, or API changes, and no other page links to this one.

## Deployment

Không cần làm gì thêm. Thay đổi này không có biến môi trường mới, migration hay package mới.

## After merge

None.

## Open items

- Danger: Lỗi ở lại trên trang cho tới khi tải lại. Backend trên gói free của Render ngủ khi không có ai dùng, nên lượt xem đầu tiên sau đó có thể hết 10 giây chờ và thấy lỗi này. Trang chủ hiện cũng vậy, và M6 sửa cả hai
- Danger: M3 đặt `dish` sau token, còn trang này không gửi token. Nếu M3 không sửa trang, mọi người xem sẽ thấy "Something went wrong" cho tới M6. Dòng M3 của `docs/roadmap.md` đã ghi việc này
- Danger: API cũng trả `BAD_REQUEST` cho query mà schema từ chối, nên một backend chưa có field `dish` sẽ khiến trang báo món không tồn tại. `origin/main` đã có field này
- Danger: Ai biết id đều xem được một món đã bị lần import gần nhất ẩn đi, vì API trả món đó như mọi món khác
- Test Result: Not verified: AC2, chữ "Loading…" được đọc lên như một status, cần công nghệ hỗ trợ để xác nhận
- Test Result: Not verified: AC3, hai câu báo lỗi được đọc lên như một alert, cần công nghệ hỗ trợ để xác nhận
- Test Result: Not verified: AC4, câu báo món không tồn tại được đọc lên như một alert, cần công nghệ hỗ trợ để xác nhận
- Test Result: Not verified: AC5, câu đó được đọc lên như một alert khi id không hợp lệ, cần công nghệ hỗ trợ để xác nhận
- Test Result: Not verified: kiểm tra accessibility tự động, vì `wiki/CONVENTIONS.md` chưa ghi công cụ nào
- Test Result: Not verified: console của trình duyệt, vì `live/drive.mjs` không đọc nó
- Test Result: Not verified: trang trên trình duyệt ở đúng commit `ff4aeca`, vì `live/drive.mjs` không chạy lại sau commit này
- Test Result: Not verified: AC3 trên trình duyệt khi trả lời không có món, khi level nằm ngoài 0 đến 3, hoặc khi hết giờ chờ. Unit test che hai trường hợp đầu ở trang này
- Test Result: Ảnh chụp có huy hiệu "1 Insight" của Next.js ở chế độ dev, chưa ai mở ra xem. Nó có thể báo phiên bản Next.js có lỗ hổng đã biết, nên cần mở ra trước khi release
- Test Result: Gợi ý 🟢 còn mở của review: `respondWith` trong `apps/frontend/src/app/dishes/[id]/page.test.tsx:26-32` lặp lại helper của `apps/frontend/src/app/page.test.tsx:35-41`. Nên tách ra khi có test thứ ba cần tới

## Cost

Sessions 7 · Turns 8 · Active time 48m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 256 | 781,136 | 10,643,667 | 124,735 |
| `claude-opus-5-6`, subagents | 147 | 810,088 | 3,303,732 | 90,647 |
| Total | 403 | 1,591,224 | 13,947,399 | 215,382 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Test report](test-report.md)
- [Review](review.md)
