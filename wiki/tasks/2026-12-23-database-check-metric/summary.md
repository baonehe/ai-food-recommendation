# Summary of database-check-metric

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Kind `observability` · Risk `high`

## What changed

Backend có thêm field GraphQL công khai `databaseCheckFailures { count since }`, trả về số lần kiểm tra database bị lỗi và thời điểm tiến trình bắt đầu đếm. Số đếm nằm trong bộ nhớ của tiến trình, tăng 1 ở đúng nhánh `except Exception` đang ghi log `database.unreachable`, nên số đếm và số dòng log luôn khớp nhau. Không thêm thư viện metrics như `prometheus-client`, vì đó là dependency mới và chưa có gì thu thập số liệu.

```text
databaseReachable → is_reachable()
├─ database trả lời → true, số đếm giữ nguyên
├─ lỗi, hoặc quá 8 giây → failures.count + 1, ghi log, false
└─ check bị hủy → không đếm, không ghi log

databaseCheckFailures → đọc failures.count và failures.since từ bộ nhớ
```

Cần đọc kỹ `apps/backend/app/services/database_status.py`, nơi giữ và tăng số đếm, và dòng `UNAUTHENTICATED` của `docs/technical-design.md`, nơi field này thành một ngoại lệ công khai nữa của quy tắc cần token.

## Why

Chủ dự án không biết database có bị mất kết nối giữa các lần deploy hay không, trừ khi có người đang nhìn footer hoặc tự đọc log. Nếu không có số đếm này, một lần mất kết nối có thể trôi qua mà không ai biết. Yêu cầu là SL1 của `wiki/specs/database-check-metric.md`.

## Acceptance criteria

- [x] AC1: Tiến trình mới trả về `count` 0 và `since` theo ISO 8601 UTC, nằm giữa lúc khởi động và request đầu tiên · Evidence: `test_a_new_process_has_counted_nothing_since_it_started`, `live/failed-checks-success-1.log`
- [x] AC2: Ba lần kiểm tra lỗi tăng `count` đúng 3, một lần thành công không tăng, `since` giữ nguyên · Evidence: `test_each_failed_check_adds_one_and_a_successful_one_adds_nothing`, `live/failed-checks-success-1.log`
- [x] AC3: Sau khi restart, `count` là 0 và `since` muộn hơn trước · Evidence: `test_a_restart_starts_again_from_zero`, `live/failed-checks-failure-1.log`
- [x] AC4: Đọc số đếm không có `errors`, không mở kết nối database, không đổi `count` · Evidence: `test_reading_the_count_opens_no_database_connection`, `live/failed-checks-success-1.log`
- [x] AC5: Token sai cho cùng kết quả như không có token · Evidence: `test_a_wrong_token_gives_the_same_reply`, `live/databaseCheckFailures-success-1.log`
- [x] AC6: Field con viết sai trả về `errors` với code `BAD_REQUEST` · Evidence: `test_a_misspelled_field_is_a_bad_request_that_names_the_type`, `live/databaseCheckFailures-failure-2.log`
- [x] AC7: 20 lần lỗi cùng lúc tăng `count` đúng 20 · Evidence: `test_twenty_failures_at_once_add_twenty`
- [x] AC8: Một request chứa được cả hai field mà không có `errors`, và ba alias tăng `count` thêm 3 · Evidence: `test_one_request_can_hold_both_fields`, `test_three_aliases_add_three`, `live/failed-checks-success-1.log`
- [x] AC9: Mỗi lần lỗi ghi đúng một dòng `database.unreachable error_class=<Class>`, không có thông điệp lỗi, chuỗi kết nối hay mật khẩu · Evidence: `test_returns_false_and_logs_the_class_when_the_database_fails`, `test_a_restart_starts_again_from_zero`, `live/failed-checks-success-1.log`
- [x] AC10: Lần kiểm tra chờ hết 8 giây tăng `count` thêm 1 và ghi class `TimeoutError` · Evidence: `test_a_check_that_waits_out_its_time_adds_one`
- [x] AC11: Lần kiểm tra bị hủy không tăng `count` và không ghi log · Evidence: `test_a_cancelled_check_adds_nothing`
- [x] AC12: `docs/technical-design.md` liệt kê field và ghi ngoại lệ của quy tắc cần token · Evidence: `test_the_design_lists_the_public_field`
- [x] AC13: `docs/deploy.md` có query, điều làm số đếm về 0 và cách tìm trong log · Evidence: `test_the_deploy_page_shows_the_query_the_reset_and_the_search`, `live/databaseCheckFailures-success-1.log`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 334 pass, 0 fail: backend 295, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- `python3 tests/test_ci_workflow.py`: 8 pass, 0 fail
- Full check chạy lúc 2026-12-23T06:51:02Z, code không đổi từ đó
- Review 1 vòng: không có lỗi nào
- Chưa test cấu hình và trang xem log của Render, vì chúng nằm ngoài repository

## Evidence

Signals seen:

- Log `database.unreachable`: `test_a_restart_starts_again_from_zero` đọc hai dòng từ stderr của một tiến trình Uvicorn
- Metric `databaseCheckFailures.count`: cùng test đó đọc được số 2 qua GraphQL

Live check, log nằm trong `wiki/tasks/2026-12-23-database-check-metric/live/`:

- `databaseCheckFailures` success: pass, status 200, token sai cho cùng kết quả, `databaseCheckFailures-success-1.log`
- `databaseCheckFailures` failure: pass, field viết sai trả về `BAD_REQUEST`, `databaseCheckFailures-failure-2.log`
- `failed-checks` success: pass, 40 trên 40 điều kiện, 8 lần lỗi khớp 8 dòng log, `failed-checks-success-1.log`
- `failed-checks` failure: pass, 25 trên 25 điều kiện, số đếm về 0 sau restart, `failed-checks-failure-1.log`
- `codegen` success: pass, không đổi file nào trong `apps/frontend/src/gql`, `codegen-success-1.log`

## Merge danger

The change is safe because the failure branch of `is_reachable` runs exactly once per `false`, and never for a cancelled check. Checked by running the current code in the backend container, with a recorder in place of the logger: 20 requests at once against a stopped database gave 20 calls, three aliases gave 3, and five cancelled checks, four in the ping and one waiting for a slot, gave 0.

- The footer query `apps/frontend/src/graphql/database-status.graphql` reads only `databaseReachable`, whose type and result stay. Checked by reading
- Generated types in `apps/frontend/src/gql/` hold types for the app's own operations only, and even `AppInfo` has no type of its own there. A field no operation uses should change nothing. Checked by reading, and the **Codegen drift** step of CI runs it
- `apps/backend/tests/test_app_version.py:24` reloads `app.main` but not `database_status`, so `since` stays. Checked by reading
- Uvicorn configures only its own loggers (`uvicorn/config.py:109-112`), so the warning reaches stderr through Python's default handler. Not run yet: the process test of item 2 proves it
- `docs/architecture/README.md:294` and `docs/architecture/backend.md:429` exempt "the public system fields" from the token without naming them, so they stay true. Checked by reading

Đã chạy sau khi plan được duyệt: codegen ở local không đổi file nào, và test tiến trình của item 2 đọc được dòng cảnh báo trên stderr.

## Handover checklist

- [x] Acceptance criteria: 13 trên 13 có bằng chứng ở trên
- [x] Lint, type check, tests, build: đều pass trong full check lúc 2026-12-23T06:51:02Z
- [x] Architecture, design system, API contract: review vòng 1 không có 🔴
- [x] Tests for new behavior: 11 test trong `test_database_check_failures.py`, 2 test tài liệu, 1 assertion mới trong `test_database_reachable.py`
- [x] Secrets: `baozi secret-scan .` không tìm thấy key, token hay file bí mật
- [x] Documentation: `docs/technical-design.md` và `docs/deploy.md` đã cập nhật

## How to check

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- The setup of `progress.md` was half done when this session started, with an empty breakdown. This session ran `baozi commit-scope start` and `baozi red-check init` again and copied the breakdown. Undo: none needed
- `test_a_check_that_waits_out_its_time_adds_one` gives the running loop a full semaphore, `Semaphore(0)`, where the plan says the test takes the four slots one by one. The check meets the same full queue. Undo: acquire the four slots in the test
- `docs/deploy.md` shows the query as a POST with a JSON body, so the reader sees the query as written. The page's older check uses an encoded GET. Undo: encode the query in the URL

## Wiki updates

None.

## Rollback

Two-way. Revert the commit. Nothing is stored, and no client in the repository uses the field.

## Deployment

None.

## After merge

1. Trước khi release, xác nhận trên Render rằng `WEB_CONCURRENCY` không được đặt hoặc bằng 1, vì mỗi tiến trình Uvicorn giữ một số đếm riêng.
2. Sau khi deploy, gửi query trong mục "Failed database checks" của `docs/deploy.md` vài lần và kiểm tra `since` không đổi. Nếu `since` đổi mà không có restart, backend đang chạy nhiều tiến trình.
3. Nếu query lỗi hoặc `databaseReachable` trả lời khác trước, revert commit. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback; `/baozi-wiki scope` ghi được điều đó.

## Open items

- Danger: ai cũng đọc được `since`, nên biết được lúc backend deploy, crash hoặc dừng khi rảnh. Spec đã duyệt chấp nhận điều này
- Danger: vài request ẩn danh có nhiều alias có thể chiếm hết bốn chỗ kiểm tra, nên check xếp sau bị tính là lỗi `TimeoutError` dù database vẫn chạy. Plan không thêm biện pháp chặn, `docs/deploy.md` ghi cách hiểu lỗi này
- Danger: Before rollout, confirm on Render that `WEB_CONCURRENCY` is unset or 1, since each extra Uvicorn process keeps its own count. After the deploy, send the query of `docs/deploy.md:51` several times and check that `since` stays the same
- Danger: Before rollout, record who watches a release and what triggers a rollback in `wiki/SCOPE.md`, which has no `How a release reaches production, who watches it, and what triggers a rollback` section, with `/baozi-wiki scope`
- Test Result: chưa xác nhận trang log của Render tìm được `database.unreachable`, và chưa biết Render giữ log bao lâu

## Cost

Sessions 4 · Turns 5 · Active time 32m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 124 | 463,068 | 5,502,582 | 70,013 |
| `claude-sonnet-5-6` | 11 | 72,647 | 213,459 | 1,694 |
| `claude-opus-5-6`, subagents | 77 | 577,617 | 1,556,594 | 60,621 |
| Total | 212 | 1,113,332 | 7,272,635 | 132,328 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
- [Test report](test-report.md)
- [database-check-metric spec](../../specs/database-check-metric.md)
