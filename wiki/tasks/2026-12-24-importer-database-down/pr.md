# Pull request

## Issue

Khi database tắt, lệnh import in traceback dài và thoát với mã 1, trùng với mã của file có dòng sai. Người chạy import không biết cần sửa file hay chỉ cần bật database rồi chạy lại.

## Solution

`main()` của lệnh import bắt `DBAPIError` của SQLAlchemy quanh cả hai kết nối, rồi hỏi hàm mới `is_unavailable` trong `app/db.py`. Database không kết nối được hoặc bị mất giữa chừng cho ra một dòng cố định trên stderr và mã thoát 3. Mọi lỗi database khác được raise lại như cũ.

```text
is_unavailable(error)
  kết nối đang dùng bị mất, bất kể class lỗi     → True
  OperationalError không có SQLSTATE              → True, vì chưa kết nối được
  lỗi khác, như chờ lock, deadlock, schema cũ     → False, raise lại
```

Cách kết nối lại để hỏi database lần nữa đã bị bỏ, vì câu trả lời khi đó phụ thuộc vào trạng thái database một lúc sau.

Cần đọc kỹ `is_unavailable` trong `apps/backend/app/db.py` và khối `try` trong `apps/backend/app/importer.py`.

## Danger

Risk high (raised from low by security).

- `apps/backend/tests/test_importer_cli.py:240-244` and `:271-272`: expect `OperationalError` to leave `main()` on a deadlock or a lock. PostgreSQL gives both a SQLSTATE, so they are raised again. The lock timeout was measured, and the deadlock was not run
- `apps/backend/app/db.py`: gains a function, and `get_engine` and `get_database_url` do not change. Checked by reading
- No script, CI workflow, Dockerfile, or `render.yaml` runs the import or reads its exit code. Checked by a search

Two-way. Revert the commit. No data, schema, or public contract changes.

Các mục còn mở:

- Nếu kết nối mất đúng lúc commit, không ai biết dữ liệu đã được ghi hay chưa. Import thoát với mã 3 và không nói là chưa ghi gì. Chạy lại cùng file là an toàn
- Finding 🟢 còn mở ở `apps/backend/app/db.py:27`: một file có hơn 65.535 món có thể báo `database unavailable` dù database vẫn chạy. Chưa tái hiện, và danh sách nguồn có 445 dòng

## Deployment

Không cần làm gì thêm. Thay đổi này không có biến môi trường mới, migration hay package mới.

After merge:

None.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 369 pass, 0 fail: backend 301, frontend 68
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- reused: full check chạy lúc 2026-12-24T09:30:54Z, code không đổi từ đó
- Review 2 vòng: 🔴 0, 🟡 1 đã sửa ở vòng sửa 1, 🟢 1 còn mở

Hai lần chạy full suite trước đó không có kết quả, vì container backend đang chạy thì thoát với mã 137. Chưa rõ nguyên nhân. Các lần chạy sau đều chạy hết.

- Base run: `docker compose exec -T backend uv run pytest tests/test_importer_cli.py` trên code gốc `a4d6a71` có 7 test fail, là các test task này thêm hoặc đổi cho lỗi. Chúng đều pass trên code mới
- Live check, `import` failure: trước khi sửa là fail, sau khi sửa là pass, `live/import-failure-3.log`
- Live check, `import` success: trước và sau khi sửa đều pass, `live/import-success-2.log`

Các đường dẫn `live/` nằm trong `wiki/tasks/2026-12-24-importer-database-down/`.

Chưa test:

- Supabase session pooler thật. Test dùng một pooler giả lập gửi lỗi `XX000`, không có TLS
- Trường hợp mất kết nối đúng lúc commit
- Trường hợp mạng rớt mà kết nối không đóng
