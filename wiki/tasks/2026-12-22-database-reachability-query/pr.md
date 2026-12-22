# Pull request

## Issue

Trên bản deploy, chủ dự án không phân biệt được database chết với backend chết nếu không đọc log. Lần deploy đầu tiên sắp tới, và footer (SL2) sẽ dùng field này.

## Solution

Thêm field GraphQL public `databaseReachable: Boolean!`. Mỗi check mở một connection `psycopg` async riêng và chạy `select 1`; hết 8 giây thì đóng socket của connection, nên một pooler ngừng trả lời không làm field kẹt `false`. Cách dùng pool của app đã bị bỏ vì thread treo không được giải phóng.

```
is_reachable → semaphore (4 mỗi event loop) → database.ping (connection riêng)
                 hết 8 giây → disconnect (shutdown socket) | cancel khi còn đang connect
                 mọi lỗi → false + 1 dòng warning database.unreachable
```

Đọc kỹ `apps/backend/app/services/database_status.py` và `apps/backend/app/repositories/database.py`.

## Danger

Risk high.

None: chỉ thêm field và module mới, không đổi symbol, default hay cấu hình nào mà code khác đang dùng.

Two-way. Revert commit; chưa có client nào gọi field này cho tới SL2.

- Danger: Before rollout, after the deploy, send `{ databaseReachable }` to the Render URL and confirm `true`, since the tests do not cover the Supabase session pooler or `sslmode=require`
- Danger: Before rollout, check that the session pooler's connection limit leaves room for up to 4 check connections beside the app's pool, since each check of this public field now opens its own connection
- Danger: Before rollout, record who watches a release and what triggers a rollback, since wiki/SCOPE.md has no `How a release reaches production, who watches it, and what triggers a rollback` section
- Danger: field public, không rate limit; mỗi check mở một connection mới, tối đa 4 cùng lúc, và khi bị gọi dồn dập có thể trả `false` dù database vẫn chạy
- Danger: connection check không đặt `statement_timeout` (`repositories/database.py:13`)
- Danger: `WeakKeyDictionary` không giải phóng entry của event loop đã đóng (`database_status.py:11`)

## Deployment

None.

After merge:

- Sau deploy, gửi `{ databaseReachable }` tới URL Render và xác nhận `true`
- Kiểm tra giới hạn connection của Supabase pooler còn chỗ cho 4 connection check ngoài pool của app
- Ghi ai theo dõi release và dấu hiệu nào thì rollback; `wiki/SCOPE.md` chưa có mục này

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 171 test
- lint: pass (ruff check, ruff format --check, mypy app, ESLint, Prettier, tsc --noEmit)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- full check reused: run at 2026-12-22T04:13:52Z

Chưa test: Supabase session pooler, Render, TLS.

Live check:

- `databaseReachable` success: pass, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-success-4.log`
- `databaseReachable` failure: pass, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-failure-1.log`

- Test Result: chưa thử trên Supabase session pooler, Render, TLS
- Test Result: AC2 và AC10 không được drive trên app đang chạy, chỉ có test
- Test Result: nhánh `shutdown` ném `OSError` chỉ được đọc code, test chỉ làm `os.dup` lỗi
- Test Result: tên test `..._hold_at_most_four_threads` đã lỗi thời
