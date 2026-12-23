# Plan for introspection-depth

> [!SUCCESS] Approved
> Created `2026-12-23` · Updated `2026-12-23` · Kind `hotfix` · Risk `high` · Requirement `193372435 4776`

## Agreed scope

Files: `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_introspection.py` (mới), `docker-compose.yml`, `docs/architecture/backend.md`, `docs/technical-design.md`, `docs/deploy.md`.

Trong scope: backend từ chối introspection với code `BAD_REQUEST`, trừ khi biến môi trường `GRAPHQL_INTROSPECTION` bằng `on`. `docker-compose.yml` bật biến này cho local và CI. Render không đặt biến, nên production tắt introspection.

Ngoài scope: giới hạn kích thước, alias, token hay tần suất của query thường; nâng `graphql-core` hoặc Strawberry; bỏ trang GraphiQL; release `dev` lên `main`.

## Options considered

### Option A: `tắt introspection mặc định, bật bằng biến môi trường`

Một `SchemaExtension` bỏ `MaxIntrospectionDepthRule` khỏi `execution_context.validation_rules` và thêm `NoSchemaIntrospectionCustomRule` cho từng operation. Cách này chặn cả request fragment lồng nhau lẫn request lặp alias, trên POST, GET và WebSocket. Cái giá: production không còn trả schema, trang GraphiQL ở đó mất phần docs, và có thêm một biến môi trường.

### Option B: `giữ introspection, viết lại luật có ghi nhớ`

Thay luật mặc định bằng một luật cùng giới hạn nhưng nhớ kết quả theo fragment và độ sâu, nên chạy tuyến tính. Production vẫn trả schema. Cái giá: phải tự bảo trì một bản viết lại của luật, và request lặp alias vẫn chặn được backend, nên cần thêm một giới hạn khác.

### Option C: `revert hoặc workaround`

Không có commit nào để revert, vì `graphql-core` 3.3.1 có từ commit đầu tiên của backend. Bỏ hẳn luật thì hết lỗi được báo, nhưng mở thêm đường cho introspection lồng sâu. `DisableIntrospection`, `MaxAliasesLimiter` và `QueryDepthLimiter` của Strawberry đều không sửa được, số đo nằm trong [root cause](root-cause.md).

### Recommendation

Option A, vì chỉ cách này chặn được cả hai request bằng một thay đổi. Option B để ngỏ request lặp alias.

## Breakdown

1. Viết test tái hiện: gửi request được báo ở 16 tầng qua POST, GET và WebSocket `graphql-transport-ws` khi không có `GRAPHQL_INTROSPECTION`, chờ `BAD_REQUEST` và không có data; rồi thêm extension trong `schema.py` để test qua. Cùng file có test giữ hành vi: `health`, `appInfo`, `__typename` không đổi, và query introspection chuẩn vẫn trả schema khi biến bằng `on` (AC1, AC2, AC4, AC5)
2. Test request lặp alias, 2 alias qua 7 tầng, bị từ chối như trên; chỉ giá trị `on` mới bật introspection, còn biến rỗng, `off` hay giá trị lạ đều bị từ chối (AC3)
3. Đặt `GRAPHQL_INTROSPECTION: "on"` cho service `backend` trong `docker-compose.yml`, để codegen ở local và CI vẫn đọc được schema (AC5). No test: chỉ là cấu hình, bước "Codegen drift" của CI kiểm tra
4. Ghi vào pattern 11 của `docs/architecture/backend.md` rằng validate và execute query cũng chạy trên event loop, và ba extension của Strawberry không an toàn ở phiên bản này; thêm biến vào bảng Configuration của `docs/technical-design.md` và vào `docs/deploy.md`, với lưu ý không đặt trên Render (AC1). No test: chỉ là tài liệu

## Proof

- AC1 → `nested-introspection failure`
- AC2 → `apps/backend/tests/test_introspection.py::test_nested_fragments_are_refused`
- AC3 → `apps/backend/tests/test_introspection.py::test_repeated_aliases_are_refused`, `aliased-introspection failure`
- AC4 → `apps/backend/tests/test_introspection.py::test_ordinary_queries_still_answer`
- AC5 → `apps/backend/tests/test_introspection.py::test_the_standard_introspection_query_answers_when_turned_on`, `codegen success`

## Constraints met

- C1 → test chạy trong process, `live/probe.py` chỉ gọi `127.0.0.1` trong container (item 1)
- C2 → branch `hotfix/introspection-depth` tách từ `dev`, PR vào `dev` (item 1)
- C3 → Compose đặt biến bằng `on`, CI dùng chính file Compose đó (item 3)
- C4 → thiếu biến thì tắt, `render.yaml` không đổi (item 1)
- C5 → chỉ dùng `graphql-core` và Strawberry đang có (item 1)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/graphql/schema.py`: extension từ chối introspection, thêm vào `strawberry.Schema`
- `apps/backend/tests/test_introspection.py`: test tái hiện và test giữ hành vi
- `docker-compose.yml`: bật introspection cho backend ở local và CI
- `docs/architecture/backend.md`: quy tắc về chi phí của query trên event loop
- `docs/technical-design.md`: dòng `GRAPHQL_INTROSPECTION` trong bảng Configuration
- `docs/deploy.md`: lưu ý không đặt `GRAPHQL_INTROSPECTION` trên Render
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:46-63`: `CodedErrors`, một extension đặt ngay trong file schema và gắn code `BAD_REQUEST` cho lỗi validation
- `apps/backend/app/main.py:14-19`: đọc biến môi trường bằng `os.environ.get`
- `apps/backend/tests/test_health.py:14-32`: fixture `client`, `monkeypatch` biến môi trường và cách gọi `/graphql`

## Blast radius

- `apps/frontend/codegen.ts:4`: đọc schema qua introspection từ backend của Compose, cần item 3 để chạy tiếp. Đã đọc code, chưa chạy codegen với thay đổi này
- `.github/workflows/ci.yml:38-42`: "Codegen drift" gọi `http://backend:8000/graphql` của Compose. Đã đọc code
- `apps/backend/app/main.py:20`: trang GraphiQL ở production không tải được docs, query thường vẫn chạy. Đã đọc code
- `render.yaml:9`: health check dùng `{ health }`, không phải introspection. Đã chạy thử `{ health __typename }` với luật mới
- `apps/frontend/src/`: web app không dùng introspection lúc chạy, theo tìm kiếm của agent điều tra

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Base: `dev`

## Test seams

- App thật qua `TestClient`, gồm POST, GET và WebSocket: bắt được việc introspection mở lại trên các đường này; không đo thời gian. 16 tầng chỉ mất khoảng 0,06 giây, nên test không treo khi lỗi quay lại
- `live/probe.py` trên uvicorn thật, không có biến: bắt được việc `health` bị chặn, ở 22 rồi 30 tầng; không bắt được cấu hình trên Render
- "Codegen drift" trong CI: bắt được việc Compose thiếu biến; chỉ chạy sau khi push

## Replaced tests

## Abuse cases

- Request fragment lồng nhau, không đăng nhập, qua POST, GET hoặc WebSocket → item 1
- Request lặp alias để tạo response rất lớn → item 2
- Biến đặt sai giá trị trên server làm introspection mở ngoài ý muốn → item 2

## Risks

- Riskiest: item 1, extension phải đổi luật trước khi Strawberry validate, trên mọi đường vào; bản thử trong process đã từ chối đúng qua POST, GET và `graphql-transport-ws`
- Production chỉ an toàn sau khi `dev` được release lên `main`; `dev` còn mang `databaseReachable` chưa release, nên PR đó đưa cả hai lên
- Nếu ai đó đặt `GRAPHQL_INTROSPECTION=on` trên Render, lỗ hổng mở lại
- Query thường rất lớn vẫn tốn thời gian, đo được 0,33 giây cho 5,6 KB; mức tăng không phải cấp số nhân, và nằm ngoài scope
- Risk `high`: thay đổi thuộc vùng `api` và `security`, và đổi hành vi mặc định

## Rollback

Two-way. Revert commit của hotfix qua PR vào `dev`, rồi `dev` → `main` để Render deploy lại; không có thao tác với database. Khi revert, lỗ hổng mở lại.

## Related

- [Requirement](requirement.md)
- [Root cause](root-cause.md)
