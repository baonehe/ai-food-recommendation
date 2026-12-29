# ci: shorten the CI job by cutting idle waits

## Issue

Mỗi lần CI chạy mất khoảng 4 phút, nên ai mở hoặc cập nhật PR cũng phải chờ lâu mới biết kết quả. Phần lớn thời gian là ngồi chờ, không phải kiểm tra.

## Solution

Khi chạy lại job trên máy local, thời gian giảm từ 232,6 giây xuống 93,9 giây, và mọi kiểm tra vẫn còn đủ. Năm thay đổi được giữ lại:

| Thay đổi | Trước | Sau |
| --- | --- | --- |
| Chín test chờ hết deadline 8 giây nay chờ 2 giây | 232,6 s | 197,1 s |
| Tắt `npm audit` khi `npm ci` chạy trong CI | 197,1 s | 138,5 s |
| Migrate một database cho cả phiên pytest rồi nhân bản cho từng test | 130,7 s | 118,4 s |
| Chạy test ở nền trong lúc lint, build và codegen chạy | 118,4 s | 105,8 s |
| Kiểm tra container mỗi giây lúc khởi động | 105,8 s | 95,5 s |

Đã thử tắt `fsync` của Postgres và bỏ, vì không nhanh hơn.

Cần đọc kỹ hai step `Start tests` và `Tests` trong `.github/workflows/ci.yml`, và fixture `short_check_deadline` trong `apps/backend/tests/conftest.py`.

## Danger

Risk high (raised from low by security).

The `ci` check guards `main`. Its test result now depends on the last step, which reads the exit code the background tests wrote. If a later edit drops that step, the job turns green with failing tests, and `tests/test_ci_workflow.py` does not notice.

`docker-compose.ci.yml` applies only where `COMPOSE_FILE` names it, so `docker compose up` on a developer's machine does not change.

Two-way. Revert the commit. It changes no product code, no data, and no migration.

## Deployment

Không cần làm gì thêm.

## Test Result

- Đo local: 232,6 giây trước, 93,9 giây sau, mỗi bên 3 lần chạy
- pytest: 304 pass, 0 fail
- Vitest: 80 pass, 0 fail
- Lint, type, build và codegen: pass
- Cố ý làm hỏng một fixture: step `Tests` đỏ với exit code 1
- Cố ý cho check chạy lố deadline: cả chín test liên quan đều fail
- Review: 0 🔴. Một 🟡 và một 🟢 đã sửa, reviewer chưa đọc lại bản sửa. Còn mở một 🟢: `tests/test_ci_workflow.py` chưa kiểm step `Tests` cuối

Chưa kiểm được trên local:

- Thời gian thật trên GitHub. Hãy so thời gian từng step ở lần chạy đầu của PR này.
- Thời gian pull image, khoảng 7 giây ở run 52475237532.
- Docker Engine của runner có hỗ trợ `start_interval` không, vì tính năng này cần bản 25 trở lên.
- Test nhạy thời gian có ổn định trên runner không.
