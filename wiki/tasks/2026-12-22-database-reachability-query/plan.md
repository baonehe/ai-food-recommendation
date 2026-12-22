# Plan for database-reachability-query

> [!SUCCESS] Approved
> Created `2026-12-22` · Updated `2026-12-22` · Kind `observability` · Risk `high` · Requirement `3877696331 3461`

## Agreed scope

Files: `apps/backend/app/repositories/database.py` (mới), `apps/backend/app/services/database_status.py` (mới), `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_database_reachable.py` (mới), `docs/technical-design.md`, `docs/architecture/backend.md`.

Trong scope: `databaseReachable: Boolean!` không cần token. Mọi lỗi trong lúc kiểm tra đều trả `false`, không có `errors`. Deadline nội bộ 8 giây. Mỗi lần trả `false` ghi một dòng warning, chỉ có tên exception class.

Ngoài scope: footer (SL2) và frontend; `health`, health check của Render và Docker Compose; pool và timeout trong `db.py`; cấu hình logging chung, rate limiting, R1.

Log ghi ra stderr, đọc trong log của Render hoặc `docker compose logs backend`. Không có metric, không có alert.

## Options considered

### Option A: `connection riêng cho mỗi check, tối đa 4`
Mỗi check mở một `psycopg.AsyncConnection` riêng, chạy `select 1`, rồi đóng. Khi hết 8 giây, đóng socket của connection (`shutdown` trên bản dup của fd), nên task kết thúc ngay mà không đi vào đường huỷ query của psycopg; nếu còn đang connect thì huỷ task. Một semaphore cho mỗi event loop giữ tối đa 4 check cùng lúc. Cái giá: mỗi check mở một connection mới tới Supabase trên một field public, không còn kiểm tra pool mà app đang dùng, và query không được báo huỷ phía server.

### Option B: `dùng chung một check đang chạy`
Cũng connection riêng, nhưng các request đến cùng lúc chờ chung một check, nên mỗi process thường chỉ có một connection. Cái giá: một request có thể nhận kết quả của check bắt đầu trước nó, và nhiều request `false` chỉ có một dòng log, lệch với cách đọc AC10 là mỗi lần trả `false` một dòng.

### Recommendation
Option A: giữ nguyên nghĩa "mỗi request một check, mỗi `false` một dòng log" của AC10 và đúng hướng developer đã chọn là một connection riêng cho mỗi check.

## Breakdown

1. Thêm field `databaseReachable` chạy `select 1` qua repository và service: trả `true` khi database chạy, không token hay token sai đều được; field viết sai trả `errors` (AC1, AC3, AC4)
2. Chạy mỗi check trên một connection `psycopg` async riêng với deadline 8 giây, hết hạn thì đóng socket của connection để task kết thúc ngay, tối đa 4 check cùng lúc trên mỗi event loop; khi proxy ngừng chuyển dữ liệu của ít nhất 4 check đồng thời giữa query, field trả `false` trong 10 giây, rồi trả `true` lại trong 20 giây sau khi proxy chạy lại; tham số connection lấy từ `get_engine().dialect.create_connect_args(get_engine().url)` để password có ký tự đặc biệt và `sslmode` được giữ nguyên; bỏ executor riêng (AC2, AC5)
3. Trả `false` cho mọi lỗi khác (database dừng, không trả lời, sai password, thiếu `DATABASE_URL`) và ghi đúng một dòng warning chỉ có tên class; không logger nào ghi host, port, password hay traceback, kể cả khi hết deadline; `health` vẫn `ok` (AC2, AC10)
4. Thêm `databaseReachable` vào phần GraphQL contract của `docs/technical-design.md`, sửa câu "Every new field needs a token" để ghi field này là ngoại lệ public, và thêm hai dòng cho `repositories/database.py` và `services/database_status.py` vào bảng mục 9 của `docs/architecture/backend.md` (C1). No test: chỉ là tài liệu

## Proof

- AC1 → `apps/backend/tests/test_database_reachable.py::test_returns_true_without_a_token`
- AC2 → `apps/backend/tests/test_database_reachable.py::test_returns_false_then_true_again_after_a_proxy_stops_forwarding`, `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`, `apps/backend/tests/test_database_reachable.py::test_returns_false_within_ten_seconds_when_twenty_concurrent_checks_hang`
- AC3 → `apps/backend/tests/test_database_reachable.py::test_returns_true_with_a_wrong_token`
- AC4 → `apps/backend/tests/test_database_reachable.py::test_a_misspelled_field_returns_errors`
- AC5 → `apps/backend/tests/test_database_reachable.py::test_returns_true_for_twenty_concurrent_queries`
- AC10 → `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`, `apps/backend/tests/test_database_reachable.py::test_a_timed_out_check_logs_one_line_and_no_database_address`

## Constraints met

- C1 → field GraphQL trong `Query`, không có permission class (item 1)
- C2 → response chỉ là boolean, log chỉ có `type(error).__name__`; đóng socket khi hết hạn nên psycopg không huỷ query và không ghi log riêng; mọi task check đều được lấy exception (item 3)
- C3 → chỉ chạy `select 1` (item 1)
- C4 → không sửa resolver `health`, `render.yaml`, `docker-compose.yml`; test khẳng định `health` vẫn `ok` (item 3)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/repositories/database.py`: `ping()` async trên connection riêng, lấy tham số connection từ dialect của engine, đóng socket khi được yêu cầu
- `apps/backend/app/services/database_status.py`: deadline, giới hạn 4 check, bắt lỗi, ghi log
- `apps/backend/app/graphql/schema.py`: field `databaseReachable`
- `apps/backend/tests/test_database_reachable.py`: test cho các acceptance criteria, có proxy ngừng chuyển dữ liệu
- `docs/technical-design.md`: ghi field mới vào GraphQL contract
- `docs/architecture/backend.md`: hai dòng module mới ở mục 9
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:72-80`: resolver `async`
- `apps/backend/app/db.py:7-22`: `get_database_url()` và `connect_timeout` 3 giây, giữ nguyên `db.py`
- `apps/backend/tests/test_health.py:8-24`: fixture `client`, `unreachable_database`
- `apps/backend/tests/test_event_loop.py:30-45`: gửi request đồng thời bằng `httpx2.ASGITransport`
- Logger: `logging.getLogger(__name__)`

## Blast radius

None: chỉ thêm field và module mới, không đổi symbol, default hay cấu hình nào mà code khác đang dùng.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`

## Test seams

- HTTP `POST /graphql` qua `TestClient` và `httpx2.ASGITransport` với Postgres thật: bắt lỗi ở schema, service, repository; không bắt được hành vi trên Render và Supabase
- Một TCP proxy trong test chuyển tiếp tới Postgres thật và ngừng chuyển khi thấy `select 1`: bắt được connection mở nhưng không trả lời và việc hồi phục; đặt `sslmode=disable` nên không bắt được hành vi qua TLS
- Test hết hạn đọc mọi logger qua `caplog`, chạy qua `httpx2.ASGITransport` và đợi task xong trong cùng event loop: bắt được dòng log thừa của psycopg và asyncio; không bắt được mọi message khác của libpq
- Deadline và giới hạn 4: thay `ping` bằng coroutine chờ lâu, đếm số đang chạy; không tái hiện connection thật
- Password có khoảng trắng và `@` cùng `sslmode` trong URL: kiểm tra tham số connection được giữ nguyên; không chạy qua TLS thật
- `caplog` trên mọi logger: kiểm tra không có host, port, password

## Signals

- Log: `database.unreachable` in apps/backend/app/services/database_status.py, fields error_class, level warning
- Health: `databaseReachable` checks Postgres bằng `select 1`

## Risks

- Riskiest: item 2, đóng socket bên dưới psycopg phải làm task kết thúc ngay trên cả asyncio lẫn uvloop; nếu không, task còn mất tới 10 giây để dọn (đo qua proxy local)
- Đóng socket không báo huỷ query phía server, query `select 1` có thể còn nằm trên server cho tới khi server tự đóng
- Field public, không rate limit: mỗi check mở một connection mới, tối đa 4 cùng lúc, chiếm chỗ trong giới hạn connection của Supabase pooler; khi bị gọi dồn dập, check xếp hàng quá 8 giây trả `false` dù database vẫn chạy
- Chưa thử trên Supabase session pooler và Render, kể cả `sslmode=require`
- Project chưa cấu hình logging, nên dòng warning ra stderr không có level hay thời gian
- Risk `high`: `baozi risk-areas --plan` báo `api`, `data`, `security`

## Abuse cases

- Gọi không token hoặc token sai để lấy thêm thông tin → item 1
- Gọi dồn dập khi database treo để giữ request mở và mở nhiều connection → item 2
- Một request lặp `databaseReachable` hàng trăm lần bằng alias → item 2
- Đọc password hoặc địa chỉ database qua response hay log khi kiểm tra lỗi → item 3

## Rollback

Two-way. Revert commit; chưa có client nào gọi field này cho tới SL2.

## Related

- [Requirement](requirement.md)
- [Plan trước](plan.v1.md)
- [Review](review.md)
- [health-status spec](../../specs/health-status.md)
