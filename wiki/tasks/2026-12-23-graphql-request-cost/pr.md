# Pull request

## Issue

Bất kỳ ai trên internet cũng làm backend ngừng trả lời khoảng nửa phút bằng một request 2,4 KB, không cần tài khoản. Trong lúc đó mọi người dùng phải chờ, và health check của Render không nhận được trả lời.

## Solution

Mỗi yếu tố làm tăng chi phí của một request GraphQL nay có giới hạn riêng: 64 KB cho body POST và cho message WebSocket, 1.000 token, 100 phần cho cả query, và 5.000 lần so sánh field. Cách này chỉ dùng graphql-core, Strawberry, Starlette và Uvicorn đang cài, nên không thêm dependency và không cần cấu hình mới trên Render. Cách chỉ nhận query có sẵn trong danh sách đã bị bỏ, vì khi đó mỗi query mới phải deploy ở cả Vercel và Render theo đúng thứ tự.

Review tìm thêm chi phí ở phần báo lỗi, nên message bị cắt ở 1.000 ký tự trước khi graphql-core lưu lại, log chỉ ghi 300 ký tự, và lỗi không còn `locations`.

```text
request
├─ body POST quá 64 KB → HTTP 413; message WebSocket quá 64 KB → đóng kết nối
├─ on_parse: quá 1.000 token → BAD_REQUEST
└─ on_validate
   ├─ RequestLimit chạy riêng: quá 100 phần → BAD_REQUEST
   ├─ IntrospectionOffByDefault → như cũ
   └─ các luật còn lại
      ├─ ShortMessages cắt message của mọi luật ở 1.000 ký tự
      └─ FieldsCanBeMerged so sánh field tối đa 5.000 lần
```

Cần đọc kỹ:

- `apps/backend/app/graphql/schema.py`: thay hai biến toàn cục của graphql-core là `MAX_FIELD_COMPARISONS` và `stringify_value`, và thay `on_error` của validation context. Một lần nâng graphql-core có thể đổi tên chúng
- `apps/backend/app/main.py`: middleware giới hạn body nằm bên trong CORS, để lỗi 413 vẫn có header CORS
- `apps/backend/Dockerfile`: giới hạn WebSocket nằm trong lệnh khởi động, nên start command đặt riêng trên Render sẽ làm mất nó

## Danger

Risk high.

- `apps/frontend/src/lib/graphql-client.ts:33-34` reads only `errors[0].extensions.code`, so the missing `locations` do not reach it. Checked by reading
- Type generation: its largest schema query counts 89 of the 100 parts and 191 of the 1,000 tokens. Checked by running graphql-js in the frontend container
- `render.yaml:9` sends a GET query with one field. Checked by reading
- `apps/backend/tests/test_graphql_dish.py` sends 100 equal fields, which need 4,950 of the 5,000 comparisons, and a 10,000-character id. Checked by reading, and the full suite runs it
- `apps/backend/tests/test_dish_spice_level_migration.py:181` runs the start command of the image with a stub that ignores flags. Checked by reading

Two-way. Revert the commits. No data and no stored state change, and no client depends on the refusals.

- Nhánh này còn chứa task dish-spice-level chưa có trong `dev`, nên PR vào `dev` mang theo cả hai, gồm cả migration một chiều `0003`
- Không có giới hạn số request của mỗi client, nên nhiều request rẻ gửi cùng lúc vẫn làm chậm backend. Requirement để phần này ngoài phạm vi
- Before rollout, record how a release reaches production, who watches it, and what triggers a rollback in `wiki/SCOPE.md`, which has no such section
- Before rollout, confirm in the Render dashboard that no start command overrides the image's `CMD`, because an override would drop the WebSocket limit, and that `GRAPHQL_INTROSPECTION` is not set to `on` there
- Before rollout, after the deploy, check `health` and the app's own queries on Render, and send no hostile request there, as C1 requires
- `apps/backend/app/graphql/schema.py:68`: `lru_cache` giữ 100 giá trị argument gần nhất sau khi request kết thúc, ước tính 20 đến 45 MB khi xấu nhất. Gợi ý của review
- `apps/backend/app/graphql/schema.py:279`: lỗi resolver chủ động trả về, như `Invalid key`, vẫn ghi traceback, nên request 1,2 KB ghi được 47 KB log. Code cũ cũng vậy. Gợi ý của review
- `docs/architecture/backend.md:470`: dòng về `RecursionError` nói quá rộng, vì body JSON lồng quá sâu vẫn ghi traceback 7,5 KB và trả HTTP 500. Code cũ cũng vậy. Gợi ý của review

## Deployment

- Không có biến môi trường mới, không có migration, không cài package mới
- Máy local đang chạy cần `docker compose up -d backend` để container nhận giới hạn WebSocket

After merge:

1. Trước khi release `dev` lên `main`, xác nhận trên Render dashboard rằng không có start command nào ghi đè `CMD` của image, và `GRAPHQL_INTROSPECTION` không đặt là `on`.
2. Release `dev` lên `main`, vì chỉ khi đó production mới được bảo vệ.
3. Sau khi deploy, kiểm tra `{ health }` trả về `ok` và các query của web app vẫn chạy. Không gửi request gây nghẽn lên production.
4. Nếu `health` hoặc web app lỗi sau khi deploy, rollback như trên. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 323 pass, 0 fail: backend 284, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-23T04:17:54Z, code không đổi từ đó
- Review 4 vòng: 2 lỗi chặn và 5 lỗi nên sửa đều đã sửa, còn 3 gợi ý

Base run: `Failed 23`, là số test mới hoặc đã đổi bị fail khi chạy trên commit gốc.

Live check, trên uvicorn thật ở `127.0.0.1` trong container local, không đặt `GRAPHQL_INTROSPECTION` như production, trừ lượt đọc schema và codegen:

- `request-cost` failure: pass, 15 trên 15 điều kiện, trước khi sửa thì fail, xem bảng dưới
- `request-cost` success: pass, 5 trên 5, gồm query của app và query đọc schema
- `request-measure` success: pass, 594 dạng thiết kế và 11.688 dạng ngẫu nhiên, chậm nhất 0,069 s so với hạn 0,25 s
- `websocket-limit` success: pass, message 65.536 byte được trả lời
- `websocket-limit` failure: pass, message 65.537 byte bị đóng kết nối với code 1009, body POST 65.537 byte nhận 413, và `health` vẫn trả lời
- `codegen` success: pass, không đổi file nào trong `apps/frontend/src/gql`

| Request | Kích thước | Trước | Sau |
| --- | --- | --- | --- |
| 98 field xung đột trong 99 tầng `... { }` | 2.442 byte | 29,656 s | 0,007 s |
| 334 fragment không tồn tại trong 99 tầng | 3.357 byte | 2,897 s | 0,010 s |
| 100 field, mỗi field 100 argument | 59.803 byte | 4,548 s | 0,005 s |
| 50 field, mỗi field 100 phần tử, trong 40 tầng | 11.024 byte | 20,887 s | 0,008 s |
| 98 field xung đột sau 62.400 dấu xuống dòng | 64.050 byte | 34,272 s | 0,002 s |

Log nằm trong `wiki/tasks/2026-12-23-graphql-request-cost/live/`.

Chưa test hoặc chưa xác minh:

- Chưa đo tốc độ và bộ nhớ của server production trên Render. Mọi số đo đều từ máy development
- `python3 tests/test_ci_workflow.py` pass trước vòng review nhưng chưa chạy lại, vì lệnh chưa được cấp quyền. Các file nó đọc không đổi từ đó, và CI cũng chạy nó
- Live check chỉ gọi `dish` với id không tồn tại. Trường hợp có dữ liệu do `test_graphql_dish.py` kiểm tra
- Chưa chạy bước "Codegen drift" trong CI, vì bước này chỉ chạy sau khi push. Codegen ở local không đổi file nào
