# Plan for database-reachability-query

> [!SUCCESS] Approved
> Created `2026-12-22` · Updated `2026-12-22` · Kind `observability` · Risk `high` · Requirement `3877696331 3461`

## Agreed scope

Files: `apps/backend/app/repositories/database.py` (mới), `apps/backend/app/services/database_status.py` (mới), `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_database_reachable.py` (mới), `docs/technical-design.md`.

Trong scope: `databaseReachable: Boolean!` không cần token. Mọi lỗi trong lúc kiểm tra đều trả `false`, không có `errors`. Deadline nội bộ 8 giây. Mỗi lần trả `false` ghi một dòng warning, chỉ có tên exception class.

Ngoài scope: footer (SL2) và frontend; `health`, health check của Render và Docker Compose; pool và timeout trong `db.py`; cấu hình logging chung, rate limiting, R1.

Log ghi ra stderr, đọc trong log của Render hoặc `docker compose logs backend`. Không có metric, không có alert.

## Options considered

### Option A: `shared engine + deadline`
Chạy `select 1` qua `get_engine()` hiện có, bằng `run_in_executor` trên một `ThreadPoolExecutor` riêng có 4 worker, bọc bằng `asyncio.wait_for` 8 giây. Kiểm tra đúng pool mà app đang dùng, và giữ tối đa 4 thread cùng 4 connection. Cái giá: khi hết deadline, thread vẫn chạy tiếp và timeout của engine không bảo đảm kết thúc được nó.

### Option B: `dedicated engine`
Một engine riêng với `NullPool` và timeout riêng cho việc kiểm tra. Không phải chờ pool. Cái giá: mỗi request mở một connection mới tới Supabase trên một field public, không phản ánh pool thật, và connect timeout cộng statement timeout vẫn không bảo đảm được một giới hạn tổng.

### Recommendation
Option A: chỉ deadline của `wait_for` bảo đảm được giới hạn 10 giây cho mọi nguyên nhân, kể cả lúc chờ pool hoặc chờ thread, điều mà Option B không làm được.

## Breakdown

1. Thêm field `databaseReachable` chạy `select 1` qua repository và service: trả `true` khi database chạy, không token hay token sai đều được; field viết sai trả `errors` (AC1, AC3, AC4)
2. Chạy check trên executor riêng 4 worker với deadline 8 giây, trả `false` khi hết hạn, kể cả khi 20 request hoặc nhiều alias treo cùng lúc; `appMeta` vẫn trả lời trong lúc đó; 20 request đồng thời với database chạy đều `true` (AC2, AC5)
3. Trả `false` cho mọi lỗi khác (database dừng, không trả lời, sai password, thiếu `DATABASE_URL`) và ghi một dòng warning chỉ có tên class, `health` vẫn `ok` (AC2, AC10)
4. Thêm `databaseReachable` vào phần GraphQL contract của `docs/technical-design.md`, và sửa câu "Every new field needs a token" để ghi field này là ngoại lệ public (C1). No test: chỉ là tài liệu

## Proof

- AC1 → `apps/backend/tests/test_database_reachable.py::test_returns_true_without_a_token`
- AC2 → `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`, `apps/backend/tests/test_database_reachable.py::test_returns_false_within_ten_seconds_when_twenty_concurrent_checks_hang`
- AC3 → `apps/backend/tests/test_database_reachable.py::test_returns_true_with_a_wrong_token`
- AC4 → `apps/backend/tests/test_database_reachable.py::test_a_misspelled_field_returns_errors`
- AC5 → `apps/backend/tests/test_database_reachable.py::test_returns_true_for_twenty_concurrent_queries`
- AC10 → `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`

## Constraints met

- C1 → field GraphQL trong `Query`, không có permission class (item 1)
- C2 → response chỉ là boolean, log chỉ có `type(error).__name__`, không `exc_info`, không message (item 3)
- C3 → chỉ chạy `select 1` (item 1)
- C4 → không sửa resolver `health`, `render.yaml`, `docker-compose.yml`; test khẳng định `health` vẫn `ok` (item 3)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/repositories/database.py`: hàm `ping()` chạy `select 1`
- `apps/backend/app/services/database_status.py`: deadline, bắt lỗi, ghi log
- `apps/backend/app/graphql/schema.py`: field `databaseReachable`
- `apps/backend/tests/test_database_reachable.py`: test cho các acceptance criteria
- `docs/technical-design.md`: ghi field mới vào GraphQL contract
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:72-80`: resolver `async` gọi việc blocking qua `asyncio.to_thread`
- `apps/backend/app/repositories/app_meta.py:16-20`: mở `Session(get_engine())` cho mỗi lần gọi
- `apps/backend/tests/test_health.py:8-24`: fixture `client`, `unreachable_database`, `get_engine.cache_clear()`
- `apps/backend/tests/test_event_loop.py:30-45`: gửi request đồng thời bằng `httpx2.ASGITransport`
- `apps/backend/app/db.py:14-22`: các timeout sẵn có, giữ nguyên
- Logger: None: backend chưa có logger nào, nên dùng `logging.getLogger(__name__)`

## Blast radius

None: chỉ thêm field và module mới, không đổi symbol, type, default hay cấu hình nào mà code khác đang dùng. Codegen của frontend chỉ sinh type cho các document trong `apps/frontend/src/graphql/`. Phần dùng chung là thread pool và connection pool, ghi ở **Risks**.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`

## Test seams

- HTTP `POST /graphql` qua `TestClient` và `httpx2.ASGITransport` với Postgres thật: bắt lỗi ở schema, service, repository; không bắt được hành vi trên Render và Supabase
- Database không trả lời: một TCP listener nhận kết nối rồi im lặng; bắt được đường `connect_timeout`, không bắt được database treo giữa chừng một query
- Deadline: thay `ping` bằng hàm chờ một `threading.Event`, dùng deadline thật, set event trước khi test kết thúc để trả lại worker; bắt được cả chờ pool lẫn chờ thread, không tái hiện pool thật bị cạn
- Giới hạn: `test_app_meta_answers_while_checks_hang` và `test_many_aliases_in_one_request_hold_at_most_four_threads` đếm số lần `ping` đang chạy, khẳng định không quá 4; không tái hiện được database ngừng trả lời trên connection đã nằm trong pool
- `caplog` trên logger `app.services.database_status`: kiểm tra `record.getMessage()` có tên class (handler mặc định chỉ in message, nên tên class phải nằm trong message `database.unreachable error_class=%s`) và level; không bắt được cách uvicorn in nó ra
- Test lỗi parametrize: database dừng (`UNREACHABLE_URL`), database im lặng (TCP listener), sai password trên Postgres thật, thiếu `DATABASE_URL`; mỗi case và test treo 20 request đều gọi thêm `health` và khẳng định `ok`

## Abuse cases

- Gọi không token hoặc token sai để lấy thêm thông tin → item 1
- Gọi dồn dập khi database treo để giữ request mở → item 2
- Một request lặp `databaseReachable` hàng trăm lần bằng alias → item 2
- Đọc password hoặc connection string qua response hay log khi kiểm tra lỗi → item 3

## Signals

- Log: `database.unreachable` in apps/backend/app/services/database_status.py, fields error_class, level warning
- Health: `databaseReachable` checks Postgres bằng `select 1`

## Risks

- Riskiest: item 2, thread bị treo có thể không bao giờ được giải phóng, nên executor riêng phải chặn được số thread và connection bị giữ
- Reviewer báo: qua một proxy ngừng chuyển dữ liệu, thread dùng connection trong pool vẫn sống sau 60 giây. Thử nghiệm này chưa được chạy lại
- Nếu cả 4 worker không bao giờ được giải phóng, field có thể trả `false` cả sau khi database hồi phục, cho tới khi restart. Đây là suy luận, chưa kiểm chứng, và ảnh hưởng tới AC9 của SL2
- Field public, không rate limit và không giới hạn alias: khi bị gọi dồn dập, check xếp hàng quá 8 giây sẽ trả `false` dù database vẫn chạy, và mỗi lần `false` thêm một dòng log. Spec đã để rate limiting ngoài scope
- Project chưa cấu hình logging, nên dòng warning ra stderr qua handler mặc định của Python, dòng đó không có level hay thời gian
- Risk `high`: `baozi risk-areas --plan` báo `api`, `data`, `security`

## Rollback

Two-way. Revert commit; chưa có client nào gọi field này cho tới SL2.

## Related

- [Requirement](requirement.md)
- [health-status spec](../../specs/health-status.md)
