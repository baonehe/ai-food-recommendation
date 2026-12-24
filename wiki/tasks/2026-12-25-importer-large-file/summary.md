# Summary of importer-large-file

> [!NOTE] Draft
> Created `2026-12-25` · Updated `2026-12-25` · Kind `fix` · Risk `low`

<!-- `baozi task-advance` writes the status line from state.yml, Merged once the
     PR is merged, which closes the task. Set Updated whenever this file
     changes. -->

## What changed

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

## Why

Khi import một file có từ 65.535 món trở lên, lệnh import báo `database unavailable` và thoát với mã 3 dù database vẫn chạy. Người chạy import đi kiểm tra một database không hỏng, và chạy lại file đó lần nào cũng lỗi như vậy.

## Acceptance criteria

- [x] AC1: a valid file with 65,536 dishes prints its counts, exits with 0, and leaves every dish stored and visible · Evidence: `live/import-success-3.log`
- [x] AC2: the largest number of parameters in one statement does not grow with the number of restaurants or dishes · Evidence: `test_a_larger_file_sends_no_larger_statement[50-dishes]` and `[50-restaurants]`
- [x] AC3: a restaurant or dish missing from a new file is hidden, and is visible again after an import that holds it · Evidence: `test_rows_missing_from_a_new_import_are_hidden_and_come_back`
- [x] AC4: a query the client library refuses leaves the import as that error, never prints `database unavailable`, and leaves the catalog unchanged · Evidence: `test_an_import_whose_query_is_refused_is_not_an_unavailable_database`
- [x] AC5: an unavailable or lost database still prints only the `database unavailable` line, exits with 3, and leaves the catalog unchanged · Evidence: `test_an_import_without_a_usable_database_fails`, `test_an_import_that_loses_the_database_writes_nothing`, `live/import-failure-2.log`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 372 pass, 0 fail: backend 304, frontend 68
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- reused: full check chạy lúc 2026-12-24T19:58:50Z, code không đổi từ đó
- Review 1 vòng: 🔴 0, 🟡 0, 🟢 0

Phần chưa test nằm trong Open items.

## Evidence

- Base run: `docker compose exec -T backend uv run pytest --tb=line tests/test_catalog_import.py tests/test_importer_cli.py` trên code gốc `ba4f31f` có 3 test fail, đúng là 3 test mới của task này. Chúng đều pass trên code mới
- Live check, `import` success với 65.536 món: trước khi sửa là fail với mã 3, sau khi sửa là pass với mã 0 sau 44,9 giây và 65.536 món hiển thị, `live/import-success-3.log`
- Live check, `import` failure với cổng đóng: trước và sau khi sửa đều pass, `live/import-failure-2.log`

## Merge danger

- The one fact: every real outage gives an error with no statement or an invalidated connection. Measured by running a closed port, an unknown host, a wrong password, a missing database, and a session the server ended
- `apps/backend/app/importer.py:59`: the only caller of `is_unavailable`. Checked by a search
- `apps/backend/app/graphql/schema.py:196`: does not use `is_unavailable`, so the API does not change. Checked by reading
- An empty list of ids hides every row, as `not_in` does today. Measured with an array of 0 ids
- The helper passes `mypy` in strict mode. Checked by running it

## Handover checklist

- [x] Acceptance criteria: AC1 to AC5 each have evidence above
- [x] Lint, type check, tests, build: all pass in the full check of 2026-12-24T19:58:50Z
- [x] Architecture, design system, API contract: `review.md` has no open 🔴 finding, and no screen or API changed
- [x] Tests for new behavior: the statement size and the refused query each have a test, listed under Acceptance criteria
- [x] Secrets: `baozi final-check` found none in the diff, and the diff holds no `.env` file
- [x] Documentation: `wiki/CONVENTIONS.md` holds the new rule. README, API docs, and ADRs are not touched by this change

## How to check

- High risk (raised from low by data, security): read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- The test of item 1 runs as two cases, 50 dishes and 50 restaurants, so each hide statement fails on its own. Undo by merging the two parameter sets into one test body.
- The test of item 1 checks that the larger file sends no more parameters than the smallest one, where AC2 says the same number. A smaller count cannot stop an import. Undo by replacing `<=` with `==`.
- The array parameter follows `all_(literal(...))` from the docstring of `sqlalchemy.all_` in the installed version 2.1.6, read in the `backend` container. The online documentation was not opened.
- `wiki/CONVENTIONS.md` names the root cause report as the source of the new rule, because its Source line named only the playbook. Undo by removing that sentence.

## Wiki updates

None deferred. The task itself updated `wiki/CONVENTIONS.md`, and `baozi wiki-pointer-check` found no broken pointer.

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Deployment

None.

## After merge

None.

## Open items

- Danger: API có cùng điểm yếu ở `apps/backend/app/graphql/schema.py:196`: một query bị thư viện từ chối sẽ thành `DATABASE_UNAVAILABLE`. Hiện không có query nào chạm tới, và task này cố ý không sửa
- Test Result: chưa import trọn vẹn file có từ 65.535 nhà hàng trở lên, hoặc file gần số dòng tối đa của `.xlsx`. Mới chỉ đo riêng câu lệnh ẩn món với 1.048.575 id
- Test Result: chưa có test cho trường hợp mạng rớt mà kết nối không đóng. Reviewer đã mô phỏng một lần bằng proxy ngừng đọc dữ liệu, `is_unavailable` trả về `True` sau 5,3 giây, và không lưu log
- Test Result: chưa test trường hợp mất kết nối đúng lúc commit

## Cost

Sessions 1 · Turns 1 · Active time 20m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 50 | 233,533 | 2,054,833 | 18,779 |
| `claude-opus-5-6`, subagents | 84 | 447,670 | 1,648,383 | 42,098 |
| Total | 134 | 681,203 | 3,703,216 | 60,877 |

## Related

- [The requirement](requirement.md)
- [The plan](plan.md)
- [The root cause report](root-cause.md)
- [The review](review.md)
- [The test report](test-report.md)
