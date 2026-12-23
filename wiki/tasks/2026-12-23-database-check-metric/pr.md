# Pull request

## Issue

Chủ dự án không biết database có bị mất kết nối giữa các lần deploy hay không, trừ khi có người đang nhìn footer hoặc tự đọc log. Nếu không có số đếm này, một lần mất kết nối có thể trôi qua mà không ai biết. Yêu cầu là SL1 của `wiki/specs/database-check-metric.md`.

## Solution

Backend có thêm field GraphQL công khai `databaseCheckFailures { count since }`, trả về số lần kiểm tra database bị lỗi và thời điểm tiến trình bắt đầu đếm. Số đếm nằm trong bộ nhớ của tiến trình, tăng 1 ở đúng nhánh `except Exception` đang ghi log `database.unreachable`, nên số đếm và số dòng log luôn khớp nhau. Không thêm thư viện metrics như `prometheus-client`, vì đó là dependency mới và chưa có gì thu thập số liệu.

```text
databaseReachable → is_reachable()
├─ database trả lời → true, số đếm giữ nguyên
├─ lỗi, hoặc quá 8 giây → failures.count + 1, ghi log, false
└─ check bị hủy → không đếm, không ghi log

databaseCheckFailures → đọc failures.count và failures.since từ bộ nhớ
```

Cần đọc kỹ `apps/backend/app/services/database_status.py`, nơi giữ và tăng số đếm, và dòng `UNAUTHENTICATED` của `docs/technical-design.md`, nơi field này thành một ngoại lệ công khai nữa của quy tắc cần token.

## Danger

Risk high.

The change is safe because the failure branch of `is_reachable` runs exactly once per `false`, and never for a cancelled check. Checked by running the current code in the backend container, with a recorder in place of the logger: 20 requests at once against a stopped database gave 20 calls, three aliases gave 3, and five cancelled checks, four in the ping and one waiting for a slot, gave 0.

- The footer query `apps/frontend/src/graphql/database-status.graphql` reads only `databaseReachable`, whose type and result stay. Checked by reading
- Generated types in `apps/frontend/src/gql/` hold types for the app's own operations only, and even `AppInfo` has no type of its own there. A field no operation uses should change nothing. Checked by reading, and the **Codegen drift** step of CI runs it
- `apps/backend/tests/test_app_version.py:24` reloads `app.main` but not `database_status`, so `since` stays. Checked by reading
- Uvicorn configures only its own loggers (`uvicorn/config.py:109-112`), so the warning reaches stderr through Python's default handler. Not run yet: the process test of item 2 proves it
- `docs/architecture/README.md:294` and `docs/architecture/backend.md:429` exempt "the public system fields" from the token without naming them, so they stay true. Checked by reading

Đã chạy sau khi plan được duyệt: codegen ở local không đổi file nào, và test tiến trình của item 2 đọc được dòng cảnh báo trên stderr.

Two-way. Revert the commit. Nothing is stored, and no client in the repository uses the field.

- Ai cũng đọc được `since`, nên biết được lúc backend deploy, crash hoặc dừng khi rảnh. Spec đã duyệt chấp nhận điều này
- Vài request ẩn danh có nhiều alias có thể chiếm hết bốn chỗ kiểm tra, nên check xếp sau bị tính là lỗi `TimeoutError` dù database vẫn chạy. Plan không thêm biện pháp chặn, `docs/deploy.md` ghi cách hiểu lỗi này
- Before rollout, confirm on Render that `WEB_CONCURRENCY` is unset or 1, since each extra Uvicorn process keeps its own count. After the deploy, send the query of `docs/deploy.md:51` several times and check that `since` stays the same
- Before rollout, record who watches a release and what triggers a rollback in `wiki/SCOPE.md`, which has no `How a release reaches production, who watches it, and what triggers a rollback` section, with `/baozi-wiki scope`

## Deployment

Không cần làm gì thêm.

After merge:

1. Trước khi release, xác nhận trên Render rằng `WEB_CONCURRENCY` không được đặt hoặc bằng 1, vì mỗi tiến trình Uvicorn giữ một số đếm riêng.
2. Sau khi deploy, gửi query trong mục "Failed database checks" của `docs/deploy.md` vài lần và kiểm tra `since` không đổi. Nếu `since` đổi mà không có restart, backend đang chạy nhiều tiến trình.
3. Nếu query lỗi hoặc `databaseReachable` trả lời khác trước, revert commit. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback; `/baozi-wiki scope` ghi được điều đó.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 334 pass, 0 fail: backend 295, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- `python3 tests/test_ci_workflow.py`: 8 pass, 0 fail
- Full check chạy lúc 2026-12-23T06:51:02Z, code không đổi từ đó
- Review 1 vòng: không có lỗi nào

Signals seen:

- Log `database.unreachable`: `test_a_restart_starts_again_from_zero` đọc hai dòng từ stderr của một tiến trình Uvicorn
- Metric `databaseCheckFailures.count`: cùng test đó đọc được số 2 qua GraphQL

Live check, log nằm trong `wiki/tasks/2026-12-23-database-check-metric/live/`:

- `databaseCheckFailures` success: pass, status 200, token sai cho cùng kết quả, `databaseCheckFailures-success-1.log`
- `databaseCheckFailures` failure: pass, field viết sai trả về `BAD_REQUEST`, `databaseCheckFailures-failure-2.log`
- `failed-checks` success: pass, 40 trên 40 điều kiện, 8 lần lỗi khớp 8 dòng log, `failed-checks-success-1.log`
- `failed-checks` failure: pass, 25 trên 25 điều kiện, số đếm về 0 sau restart, `failed-checks-failure-1.log`
- `codegen` success: pass, không đổi file nào trong `apps/frontend/src/gql`, `codegen-success-1.log`

Chưa test hoặc chưa xác minh:

- Chưa test cấu hình và trang xem log của Render, vì chúng nằm ngoài repository
- Chưa xác nhận trang log của Render tìm được `database.unreachable`, và chưa biết Render giữ log bao lâu
