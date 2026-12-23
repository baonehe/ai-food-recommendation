# Progress on database-reachability-query

> [!SUCCESS] Complete
> Created `2026-12-22` · Updated `2026-12-22` · Started at `e9105bbcfa5fa91ee1511763a36908c25fd60b53`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Thêm field `databaseReachable` chạy `select 1` qua repository và service: trả `true` khi database chạy, không token hay token sai đều được; field viết sai trả `errors` (AC1, AC3, AC4)
- [x] 2. Chạy mỗi check trên một connection `psycopg` async riêng với deadline 8 giây, hết hạn thì đóng socket của connection để task kết thúc ngay, tối đa 4 check cùng lúc trên mỗi event loop; khi proxy ngừng chuyển dữ liệu của ít nhất 4 check đồng thời giữa query, field trả `false` trong 10 giây, rồi trả `true` lại trong 20 giây sau khi proxy chạy lại; tham số connection lấy từ `get_engine().dialect.create_connect_args(get_engine().url)` để password có ký tự đặc biệt và `sslmode` được giữ nguyên; bỏ executor riêng (AC2, AC5)
- [x] 3. Trả `false` cho mọi lỗi khác (database dừng, không trả lời, sai password, thiếu `DATABASE_URL`) và ghi đúng một dòng warning chỉ có tên class; không logger nào ghi host, port, password hay traceback, kể cả khi hết deadline; `health` vẫn `ok` (AC2, AC10)
- [x] 4. Thêm `databaseReachable` vào phần GraphQL contract của `docs/technical-design.md`, sửa câu "Every new field needs a token" để ghi field này là ngoại lệ public, và thêm hai dòng cho `repositories/database.py` và `services/database_status.py` vào bảng mục 9 của `docs/architecture/backend.md` (C1). No test: chỉ là tài liệu

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify skipped: 88 lines

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
