# Pull request

## Issue

Khi import một file có từ 65.535 món trở lên, lệnh import báo `database unavailable` và thoát với mã 3 dù database vẫn chạy. Người chạy import đi kiểm tra một database không hỏng, và chạy lại file đó lần nào cũng lỗi như vậy.

## Solution

Hai câu lệnh ẩn nhà hàng và món trong `write_catalog` giờ gửi toàn bộ id trong một tham số mảng của PostgreSQL, qua hàm mới `_not_among`. Trước đây mỗi id là một tham số, và thư viện kết nối từ chối câu lệnh có hơn 65.535 tham số. `is_unavailable` cũng chỉ coi lỗi không có SQLSTATE là mất database khi lỗi đó không gắn với câu lệnh nào.

```text
is_unavailable(error)
  kết nối đang dùng bị mất                                → True
  OperationalError, không SQLSTATE, không gắn câu lệnh     → True, vì chưa kết nối được
  OperationalError, không SQLSTATE, có câu lệnh            → False, thư viện từ chối gửi (mới)
  lỗi khác                                                → False, raise lại
```

Cách dùng bảng tạm đã bị bỏ. Với 1.048.575 id, số dòng tối đa của một sheet `.xlsx` không tính header, câu lệnh dùng mảng mất 1,29 giây trong giới hạn 5 giây, nên bảng tạm không đem lại lợi ích gì thêm.

Cần đọc kỹ `_not_among` trong `apps/backend/app/repositories/catalog.py` và `is_unavailable` trong `apps/backend/app/db.py`.

## Danger

Risk high (raised from low by data, security).

- The one fact: every real outage gives an error with no statement or an invalidated connection. Measured by running a closed port, an unknown host, a wrong password, a missing database, and a session the server ended
- `apps/backend/app/importer.py:59`: the only caller of `is_unavailable`. Checked by a search
- `apps/backend/app/graphql/schema.py:196`: does not use `is_unavailable`, so the API does not change. Checked by reading
- An empty list of ids hides every row, as `not_in` does today. Measured with an array of 0 ids
- The helper passes `mypy` in strict mode. Checked by running it

Two-way. Revert the commit. No data, schema, or public contract changes.

Mục còn mở:

- API có cùng điểm yếu ở `apps/backend/app/graphql/schema.py:196`: một query bị thư viện từ chối sẽ thành `DATABASE_UNAVAILABLE`. Hiện không có query nào chạm tới, và task này cố ý không sửa

## Deployment

Không cần làm gì thêm. Thay đổi này không có biến môi trường mới, migration hay package mới.

After merge:

None.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 372 pass, 0 fail: backend 304, frontend 68
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- reused: full check chạy lúc 2026-12-24T19:58:50Z, code không đổi từ đó
- Review 1 vòng: 🔴 0, 🟡 0, 🟢 0

Bằng chứng:

- Base run: `docker compose exec -T backend uv run pytest --tb=line tests/test_catalog_import.py tests/test_importer_cli.py` trên code gốc `ba4f31f` có 3 test fail, đúng là 3 test mới của task này. Chúng đều pass trên code mới
- Live check, `import` success với 65.536 món: trước khi sửa là fail với mã 3, sau khi sửa là pass với mã 0 sau 44,9 giây và 65.536 món hiển thị, `live/import-success-3.log`
- Live check, `import` failure với cổng đóng: trước và sau khi sửa đều pass, `live/import-failure-2.log`

Các đường dẫn `live/` nằm trong `wiki/tasks/2026-12-25-importer-large-file/`.

Chưa test:

- Import trọn vẹn file có từ 65.535 nhà hàng trở lên, hoặc file gần số dòng tối đa của `.xlsx`. Mới chỉ đo riêng câu lệnh ẩn món với 1.048.575 id
- Trường hợp mạng rớt mà kết nối không đóng. Reviewer đã mô phỏng một lần bằng proxy ngừng đọc dữ liệu, `is_unavailable` trả về `True` sau 5,3 giây, và không lưu log
- Trường hợp mất kết nối đúng lúc commit
