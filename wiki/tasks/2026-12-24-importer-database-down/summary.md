# Summary of importer-database-down

> [!NOTE] Draft
> Created `2026-12-24` · Updated `2026-12-24` · Kind `fix` · Risk `low`

<!-- `baozi task-advance` writes the status line from state.yml, Merged once the
     PR is merged, which closes the task. Set Updated whenever this file
     changes. -->

## What changed

`main()` của lệnh import bắt `DBAPIError` của SQLAlchemy quanh cả hai kết nối, rồi hỏi hàm mới `is_unavailable` trong `app/db.py`. Database không kết nối được hoặc bị mất giữa chừng cho ra một dòng cố định trên stderr và mã thoát 3. Mọi lỗi database khác được raise lại như cũ.

```text
is_unavailable(error)
  kết nối đang dùng bị mất, bất kể class lỗi     → True
  OperationalError không có SQLSTATE              → True, vì chưa kết nối được
  lỗi khác, như chờ lock, deadlock, schema cũ     → False, raise lại
```

Cách kết nối lại để hỏi database lần nữa đã bị bỏ, vì câu trả lời khi đó phụ thuộc vào trạng thái database một lúc sau.

Cần đọc kỹ `is_unavailable` trong `apps/backend/app/db.py` và khối `try` trong `apps/backend/app/importer.py`.

## Why

Khi database tắt, lệnh import in traceback dài và thoát với mã 1, trùng với mã của file có dòng sai. Người chạy import không biết cần sửa file hay chỉ cần bật database rồi chạy lại.

## Acceptance criteria

- [x] AC1: a valid file and a database that accepts no connection give one line on stderr, empty stdout, and exit 3 · Evidence: `test_an_import_without_a_usable_database_fails[stopped]`, `live/import-failure-3.log`
- [x] AC2: a wrong password or a missing database does the same · Evidence: `test_an_import_without_a_usable_database_fails[wrong password]` and `[missing database]`
- [x] AC3: the line holds no host, port, database name, user, or password · Evidence: `test_an_import_without_a_usable_database_fails` compares the whole of stderr
- [x] AC4: a database lost during the read, between the read and the write, or during the write gives the same line, exit 3, and an unchanged catalog · Evidence: `test_an_import_that_loses_the_database_writes_nothing` in three cases, `test_an_import_whose_pooler_loses_the_database_writes_nothing`
- [x] AC5: with the database down, an invalid row is still printed with exit 1 · Evidence: `test_an_invalid_file_is_reported_with_the_database_down`
- [x] AC6: another database error fails as before and never with 3 · Evidence: `test_an_import_blocked_by_a_lock_writes_nothing`, `test_an_import_into_an_older_database_fails`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 369 pass, 0 fail: backend 301, frontend 68
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- reused: full check chạy lúc 2026-12-24T09:30:54Z, code không đổi từ đó
- Review 2 vòng: 🔴 0, 🟡 1 đã sửa ở vòng sửa 1, 🟢 1 còn mở

Hai lần chạy full suite trước đó không có kết quả, vì container backend đang chạy thì thoát với mã 137. Chưa rõ nguyên nhân. Các lần chạy sau đều chạy hết.

Phần chưa test nằm trong Open items.

## Evidence

- Base run: `docker compose exec -T backend uv run pytest tests/test_importer_cli.py` trên code gốc `a4d6a71` có 7 test fail, là các test task này thêm hoặc đổi cho lỗi. Chúng đều pass trên code mới
- Live check, `import` failure: trước khi sửa là fail, sau khi sửa là pass, `live/import-failure-3.log`
- Live check, `import` success: trước và sau khi sửa đều pass, `live/import-success-2.log`

## Merge danger

- `apps/backend/tests/test_importer_cli.py:240-244` and `:271-272`: expect `OperationalError` to leave `main()` on a deadlock or a lock. PostgreSQL gives both a SQLSTATE, so they are raised again. The lock timeout was measured, and the deadlock was not run
- `apps/backend/app/db.py`: gains a function, and `get_engine` and `get_database_url` do not change. Checked by reading
- No script, CI workflow, Dockerfile, or `render.yaml` runs the import or reads its exit code. Checked by a search

## Handover checklist

- [x] Acceptance criteria: AC1 to AC6 each have evidence above
- [x] Lint, type check, tests, build: all pass in the full check of 2026-12-24T09:30:54Z
- [x] Architecture, design system, API contract: `review.md` has no open 🔴 finding, and no screen or API changed
- [x] Tests for new behavior: each new outcome has a test, listed under Acceptance criteria
- [x] Secrets: the diff of the code and the wiki pages holds no `.env` file and no key
- [x] Documentation: `wiki/operations/commands.md` lists the exit codes. README, API docs, and ADRs are not touched by this change

## How to check

- High risk (raised from low by security): read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- The first test compares stderr with the whole agreed line, so any address part added to it fails. No separate check for each part exists, because a port such as `1` or a user name could match by accident. Undo: add those checks to the test
- The exit code table also says that wrong arguments end with 2, because argparse already does that. Undo: remove the words from `wiki/operations/commands.md`
- Fix round 1 catches `DBAPIError` in `main()` where the plan names `OperationalError`, because a pooler can report a lost database as an `InternalError`. A lost connection returns 3 for any error class, and an error without a SQLSTATE returns 3 only as an `OperationalError`. Undo: catch `OperationalError` again and remove `test_an_import_whose_pooler_loses_the_database_writes_nothing`
- The write case of the second test ends the session after one full pass of `write_catalog` and before its commit, then writes again, so the test proves that rows already sent are rolled back. Undo: end the session before the first write

## Wiki updates

None deferred. The task itself updated `wiki/operations/commands.md` and `wiki/CONVENTIONS.md`, and `baozi wiki-pointer-check` found no broken pointer.

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Deployment

None.

## After merge

None.

## Open items

- Danger: nếu kết nối mất đúng lúc commit, không ai biết dữ liệu đã được ghi hay chưa. Import thoát với mã 3 và không nói là chưa ghi gì. Chạy lại cùng file là an toàn
- Danger: finding 🟢 còn mở ở `apps/backend/app/db.py:27`: một file có hơn 65.535 món có thể báo `database unavailable` dù database vẫn chạy. Chưa tái hiện, và danh sách nguồn có 445 dòng
- Test Result: chưa thử với Supabase session pooler thật. Test dùng một pooler giả lập gửi lỗi `XX000`, không có TLS
- Test Result: chưa test trường hợp mất kết nối đúng lúc commit
- Test Result: chưa test trường hợp mạng rớt mà kết nối không đóng

## Cost

Sessions 1 · Turns 2 · Active time 53m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 116 | 556,315 | 5,750,083 | 41,991 |
| `claude-opus-5-6`, subagents | 110 | 682,514 | 2,077,781 | 66,361 |
| Total | 226 | 1,238,829 | 7,827,864 | 108,352 |

## Related

- [The requirement](requirement.md)
- [The plan](plan.md)
- [The root cause report](root-cause.md)
- [The review](review.md)
- [The test report](test-report.md)
