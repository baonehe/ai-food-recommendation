# feat: thêm hook pre-push kiểm tra lint và type

## Issue

Lỗi lint hoặc type có thể lên remote và chỉ lộ ra khi CI chạy, trừ khi người phát triển nhớ tự chạy kiểm tra. Ai bật hook sẽ biết lỗi trước khi code rời máy mình.

## Solution

`.githooks/pre-push` là script shell POSIX, mỗi lần push đọc dòng `check:` trong `wiki/operations/commands.md` và chạy nó, nên đổi dòng đó không phải sửa hook. Đã bỏ cách chép lệnh vào hook, vì phải sửa thêm một file mỗi lần dòng đó đổi. Hook tự bật bằng một lệnh `git config`, ghi trong `wiki/operations/setup.md`.

Hook chặn push khi kiểm tra fail, thiếu dòng `check:`, Docker lỗi, `backend` hoặc `frontend` không chạy, hoặc container được khởi động từ thư mục khác. Cần đọc kỹ đoạn đọc ref và đoạn so thư mục bằng `-ef` trong `.githooks/pre-push`.

## Danger

Risk low.

- The "Recorded commands" step at `.github/workflows/ci.yml:18-19` runs the test file before the containers start. Read in the workflow: the stub `docker` keeps the new tests independent of them
- `DocsTest.test_pages_name_the_workflow` at `tests/test_ci_workflow.py:99-107` requires two strings in `wiki/CONVENTIONS.md`. Read in the test: the added sentence keeps both
- `core.hooksPath` replaces `.git/hooks` for every hook in a clone that sets it. The setup page says so, as AC8 asks

Two-way. A revert removes the hook and its section in the setup page. A clone that still has `core.hooksPath` set then finds no hook and pushes as before, and `git config --unset core.hooksPath` clears the setting.

- without a `.gitattributes`, a Windows clone with `core.autocrlf=true` may check out the hook with CRLF, so every push with the hook on may fail
- after the folder is renamed or moved while the containers run, the message names only `git push --no-verify`, not recreating the containers
- a failing `docker inspect` is reported as `Docker Compose failed`

## Deployment

None.

After merge:

None.

## Test Result

- `python3 tests/test_ci_workflow.py`: 26 pass, 0 fail
- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), backend 304, frontend 80
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)

Not tested: a real `git push` that makes Git call the hook against the real containers, macOS, and Windows.

- Live check: `pre-push-hook` success pass, exit 0, `wiki/tasks/2026-12-29-pre-push-hook/live/pre-push-hook-success-1.log`. Failure pass, exit 1, `wiki/tasks/2026-12-29-pre-push-hook/live/pre-push-hook-failure-1.log`. Both ran the script directly with the line Git sends, against the real containers.
- a real `git push` with the hook on was not run against the real containers, because a guard refused to set `core.hooksPath`
- no test fails if the folder test goes back to comparing `pwd -P` strings. The user accepted this gap
- the hook was not tried on macOS or Windows
- no test makes `docker compose ps -q` or `docker inspect` fail
