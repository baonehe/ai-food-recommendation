# Summary of dish-spice-level

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Kind `migration` · Risk `high`

## What changed

Mỗi món có thêm mức cay từ 0 đến 3 trong cột `dishes.spice_level`. Migration `0003` thêm cột và gán mức cho món đã lưu trong cùng một transaction, khớp chữ `cay` hoặc `ớt` trong tên bằng `re` và `unicodedata` của Python, vì cách này không phụ thuộc collation của database production. File import bắt buộc có cột `do_cay`, và field GraphQL mới `dish(id)` trả về id, tên và mức cay của một món.

Review còn tìm ra request nhỏ có thể làm nghẽn backend, nên schema có thêm `RequestLimit`: mỗi request tối đa 100 alias và 100 field, kiểm tra trước mọi luật validation khác. Giới hạn này chưa chặn hết các dạng request gây nghẽn, xem **Open items**.

```text
on_validate
├─ RequestLimitFirst → chạy riêng RequestLimit
│  └─ quá 100 alias hoặc 100 field → BAD_REQUEST, bỏ qua các luật còn lại
├─ IntrospectionOffByDefault → như trên dev
└─ các luật còn lại, rồi mới đọc database
```

Cần đọc kỹ:

- `apps/backend/alembic/versions/0003_add_dish_spice_level.py`: migration một chiều, chạy khi container khởi động
- `apps/backend/app/graphql/schema.py`: `dish` là field public cho đến M3, và `RequestLimit` áp dụng cho toàn bộ API
- `apps/backend/app/repositories/catalog.py`: `write_catalog` ghi mức cay cả khi thêm mới và khi cập nhật

## Why

Sản phẩm chưa biết món nào cay. Chủ dự án cần khai báo mức cay trong file import, và API client cần đọc được mức đó, trước khi làm sạch dữ liệu thật, để file chỉ phải chuẩn bị một lần. Nguồn: `wiki/specs/dish-spice-level.md`, slice SL1.

## Acceptance criteria

- [x] AC1: After the migration runs on a database holding visible and hidden dishes, "Mì cay", "MÌ CAY", "Lẩu (cay)", "Gà xào ớt" in both Unicode forms, and "Mì không cay" have level 2, "Trái cây" and "Phở bò" have level 0, and the other columns of every dish are unchanged · Evidence: `test_stored_dishes_get_the_level_of_the_matching_rule`
- [x] AC2: The migration succeeds on a database with no dish · Evidence: `test_an_empty_database_upgrades`
- [x] AC3: When the migration fails, the Alembic revision, the columns of `dishes`, and its rows are the same as before it ran, and the new backend version does not start · Evidence: `test_a_failed_migration_changes_nothing`, `test_an_unreachable_database_fails_the_migration`, `test_the_backend_starts_only_after_the_migration_succeeds`
- [x] AC4: When two processes run the migration at once, every dish ends with the level the matching rule of UC3 gives it · Evidence: `test_two_migrations_at_once_fill_the_levels_once`
- [x] AC5: The database rejects a direct write of -1, 4, or null as a dish's spice level, and an insert that leaves the level out, as an older import command sends · Evidence: `test_the_database_rejects_an_invalid_or_missing_level`
- [x] AC6: After an import of a file with the levels 0, 1, 2, and 3, `dish` returns the level in the file for each dish. After a second import with other levels, it returns the new ones · Evidence: `test_dish_returns_the_level_of_the_latest_import`, `live/dish-success-1.log`
- [x] AC7: When five rows hold an empty cell, the text "cay", 1.5, -1, and 4 under `do_cay`, the import prints one line per row with its number, the column name, and the reason, and the database is unchanged · Evidence: `test_each_invalid_spice_level_is_printed_and_nothing_is_written`, `live/import-failure-1.log`
- [x] AC8: A file without the `do_cay` column prints a line that contains `missing columns: do_cay`, and the database is unchanged · Evidence: `test_a_file_without_the_spice_level_column_is_refused`, `live/import-failure-1.log`
- [x] AC9: With the database down or the password wrong, the import exits with a non-zero code and writes nothing · Evidence: `test_an_import_without_a_usable_database_fails`
- [x] AC10: When two imports of the same dishes with different levels run at once, each import that exits with 0 has written its whole file, each other one has written nothing, and every dish holds the level of the import that committed last · Evidence: `test_two_imports_at_once_each_write_all_or_nothing`, `test_an_import_blocked_by_a_lock_writes_nothing`
- [x] AC11: `dish` returns a hidden dish with its level · Evidence: `test_dish_returns_a_hidden_dish`, `live/dish-success-1.log`
- [x] AC12: `dish` returns the same result with no token and with a wrong token, for as long as M3 has not shipped · Evidence: `test_dish_ignores_the_token`, `live/dish-success-1.log`
- [x] AC13: `dish` returns `BAD_REQUEST` for the ids "abc", "0", "05", "-1", and "9223372036854775808", and `NOT_FOUND` for a valid id that no dish has · Evidence: `test_dish_rejects_an_invalid_id_before_reading_the_database`, `test_dish_reports_not_found`, `live/dish-failure-1.log`
- [x] AC14: With the database stopped, `dish` returns `DATABASE_UNAVAILABLE` · Evidence: `test_dish_reports_database_unavailable`, `live/dish-failure-1.log`, both with an address where no database answers
- [x] AC15: `dish` queries sent while an import changes the level return only the old or the new level, with no `errors` · Evidence: `test_dish_returns_the_old_or_the_new_level_during_an_import`
- [x] AC16: `docs/PRD.md` lists `do_cay` in the import template. It and `PRODUCT.md` say that the MVP stores and returns the spice level but does not use it in the profile, the search, or the agent. The technical design holds the new column, the new field, and its exception to the token rule. `docs/architecture/README.md` names the same exception, and M3 in the roadmap says that it puts the field behind a token · Evidence: read in `git diff dev` of the five pages
- [x] AC17: `docs/architecture/backend.md` says that `dish` is public until M3, as `docs/architecture/README.md` does, and `wiki/GLOSSARY.md` defines the spice level and its four values · Evidence: read in `git diff dev` of the pages

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 272 pass, 0 fail: backend 233, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-22T20:10:53Z, code không đổi từ đó
- Review 5 vòng: lỗi chặn và lỗi nên sửa đều đã sửa, trừ một lỗi nên sửa mà chủ dự án chấp nhận và tách thành task riêng

Phần chưa test nằm ở **Open items**.

## Evidence

Migration, trên database ở schema của commit gốc, có 5 món. Chạy trước khi merge `dev`; `dev` không đổi migration nào và `0003` không đổi từ đó:

- `alembic upgrade head`: exit `0`, rows `5` → `5`
- `alembic upgrade head` lần hai: exit `0`, rows `5` → `5`, không đổi gì

Live check, trên uvicorn thật và database tạm trong container local, không đặt `GRAPHQL_INTROSPECTION` như production:

- `dish` success: pass, 21 trên 21 điều kiện, gồm hai lần import, món bị ẩn, và token sai
- `dish` failure: pass, 10 trên 10, gồm 5 id sai, id không có món, và database không kết nối được
- `import` failure: pass, 9 trên 9, dữ liệu không đổi sau hai file bị từ chối
- `request-limit` success: pass, 100 field trong 0,019 s, và 50 món qua alias trong 0,065 s
- `request-limit` failure: pass, xem bảng dưới
- `codegen` success: pass trên backend Compose, không đổi file nào trong `apps/frontend/src/gql`

| Request | Trước, đo trong process | Sau, trên server thật |
| --- | --- | --- |
| 702 alias xung đột, khoảng 11 KB | 43,4 s | 0,013 s |
| 702 field xung đột, không alias, khoảng 15 KB | 3,3 s, tắt log | 0,033 s |

Log nằm trong `wiki/tasks/2026-12-22-dish-spice-level/live/`.

## Merge danger

The change is safe because of one fact: Alembic runs every pending migration in one PostgreSQL transaction, so a failure or a second process leaves `dishes` either untouched or complete. **Unproven**: it was read in the source, `apps/backend/alembic/env.py:15-21`, `alembic/runtime/migration.py:409-415`, and `alembic/ddl/postgresql.py:79` of Alembic 1.20.1, and not run. The user declined a probe container on 2026-12-22, so the tests of item 2 are the first proof. The claim that two migrations at once end with the right levels is **unproven** in the same way.

Dependents outside the file list, each checked by reading:

- `apps/backend/app/importer.py:49-54` and `apps/backend/app/services/catalog_import.py:29-60` pass `Restaurant` values through and name no dish field. No change needed.
- An older import command against the new schema breaks the not-null rule, and a newer one against the old schema names a missing column. Both end in a traceback and a rolled back transaction, as E16 and C3 want.
- The backend version that still runs while Render deploys never reads `dishes`: `apps/backend/app/graphql/schema.py:10-11` imports no catalog code.
- A session that waits more than 2 seconds on the migration's lock gets `OperationalError` from the limits in `apps/backend/app/db.py:15-19`. Only an import can be that session before this version is live.
- `app_meta.schema_version` stays "1", so `appInfo` and its tests do not change.
- `apps/frontend/src/gql/graphql.ts:11-17` holds only the types of the two operations the frontend sends, so the codegen drift check of `.github/workflows/ci.yml:38-42` should stay green. The preset's source is not installed on the host and was not read, so CI is the proof.
- A running Compose backend reloads the new code before its database has `0003`. `dish` then answers `INTERNAL_ERROR` until item 4 runs the upgrade.
- No other code constructs `Dish`, runs SQL on `dishes`, or lists the schema's fields. Searched `Dish`, `dishes`, `COLUMNS`, `ten_mon`, `do_cay`, `spice`, `alembic`, and `catalog_rows` across the repository.

Đoạn trên chép từ plan. Hai điểm ghi "unproven" nay đã có test chứng minh: `test_a_failed_migration_changes_nothing` và `test_two_migrations_at_once_fill_the_levels_once`. Codegen ở local cũng không đổi file nào.

## Handover checklist

- [x] Acceptance criteria: 17 of 17, evidence above
- [x] Lint, type check, tests, build: the full check passed
- [x] Architecture, design system, API contract: `review.md` has no open 🔴 finding
- [x] Tests for new behavior: `test_dish_spice_level_migration.py`, `test_graphql_dish.py`, `test_importer_cli.py`, `test_catalog_rows.py`, `test_catalog_import.py`
- [x] Secrets: the diff holds no `.env` file and no key. The one database URL in it is an invented address in the tests
- [x] Documentation: `docs/PRD.md`, `PRODUCT.md`, `docs/technical-design.md`, `docs/architecture/README.md`, `docs/architecture/backend.md`, `docs/roadmap.md`, and `wiki/GLOSSARY.md` are updated. `docs/deploy.md` is not, see **Open items**

## How to check

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- Fix round 1: added `MaxAliasesLimiter` with a limit of 100 for the whole schema. The answer to fix it came as an Orca message from the conductor tab `term_a95c13bd-d58b-40f7-bf3a-369ad90bdca9`, not typed in this tab. Undo by removing the extension, its two tests, and the sentence in `docs/technical-design.md`.
- Fix round 2: replaced it with `AliasLimit`, which counts each aliased field written in the document once. The limit stays 100. An alias inside a fragment spread twice counts once.
- Fix round 4: the user chose on 2026-12-23 to run the alias limit before the other rules and to limit the fields of a request, and approved one more round. `RequestLimit` replaces `AliasLimit`, and `RequestLimitFirst` runs it alone before validation. The limit of 100 fields was decided without asking. A conflicting request of 100 fields takes 0.24 s with logging on, 200 fields 1.6 s, and the largest standard introspection query has 72 fields. An alias always sits on a field, so 100 fields is now the limit that decides, and the alias limit only names the cause. At most 99 aliased `dish` reads fit in one request, when they share one fragment for their fields. Undo by raising `MAX_FIELDS` in `app/graphql/schema.py` and the number in the two documents.

## Wiki updates

None. No wiki page contradicts the change, and `wiki/GLOSSARY.md` already holds the new term.

## Rollback

One-way. Once `0003` has run in production, do not revert the whole merge and do not redeploy an older image. Both lack the file `0003` while the database records that revision, so `alembic upgrade head` stops with `Can't locate revision identified by '0003'` and the backend does not start. This was read in the source of Alembic 1.20.1, and not run.

- To undo the code, revert only the application code and keep `0003_add_dish_spice_level.py`. The reverted backend then starts, since it never reads `dishes`. A client that already uses `dish` loses the field, and the reverted import command is refused, because the column is required.
- To undo the schema, or to let the older import command write again, add a forward migration `0004`. Dropping the column loses every imported level, which then comes back only from the import file or from the matching rule.

## Deployment

- Migration `0003` tự chạy khi container backend khởi động, cả ở local lẫn trên Render. Không chạy tay trên production
- Không có biến môi trường mới, không cài package mới
- File import phải có cột `do_cay`, nếu không sẽ bị từ chối

## After merge

1. Làm xong task chặn các request gây nghẽn validation trước khi release `dev` lên `main`.
2. Trước khi release, xác nhận production chưa có món nào, backup Supabase khôi phục được, và `GRAPHQL_INTROSPECTION` không được đặt trên Render.
3. Theo dõi lần deploy cho đến khi bản mới healthy. Nếu bản mới lỗi sau khi `0003` đã chạy, bản cũ sẽ không khởi động lại được. Khi đó sửa tiếp bằng một commit mới giữ nguyên `0003`, không dùng nút rollback của Render.
4. Sau khi deploy, kiểm tra `{ health }` trả về `ok` và `dish(id: "abc")` trả về `BAD_REQUEST`.
5. Thêm cột `do_cay` vào file dữ liệu trước lần import tiếp theo.
6. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Open items

- Danger: Một request nhỏ, không cần tài khoản, vẫn làm backend ngừng trả lời được. Request 2,4 KB lồng nhiều tầng `... { }` giữ event loop 22 s khi đo trong process. Điểm yếu này đã có trên `dev`. Chủ dự án chấp nhận ở task này và sẽ sửa cả nhóm trong task riêng, trước khi release `dev` lên `main`. Task đó chưa được tạo
- Danger: Before rollout, confirm in the Render dashboard that `GRAPHQL_INTROSPECTION` is not set, since the value `on` reopens the stall of round 3
- Danger: Before rollout, wiki/SCOPE.md has no section on how a release reaches production, who watches it, and what triggers a rollback; record the last two, since docs/deploy.md covers only the first
- Danger: Before rollout, plan to recover by a forward fix that keeps `0003`, never by Render's rollback or a revert of the merge, because an older image cannot start once the database records `0003` (plan.md, Rollback, read in Alembic's source and not run); docs/deploy.md does not say this
- Danger: Before rollout, watch the deploy until the new version is healthy, since an older instance still serving after a failure past the migration would not start again after a restart
- Danger: Before rollout, confirm a Supabase backup can be restored, the recovery wiki/CONVENTIONS.md names, and that production holds no dish, which rests on the owner's answer and was not counted
- Danger: Before rollout, add `do_cay` to the owner's import file before the next import, since a 15-column file is refused
- Danger: `apps/backend/app/graphql/schema.py:186`: mỗi lần `dish` trả về `NOT_FOUND` có thể ghi một log lỗi kèm traceback, nên người dò id có thể che mất lỗi thật. Gợi ý của review, chưa xác nhận trong log server
- Test Result: Chưa chạy bước "Codegen drift" trong CI, vì bước này chỉ chạy sau khi push. Codegen ở local không đổi file nào
- Test Result: Chưa đo request gây nghẽn còn lại trên server thật, chỉ đo trong process
- Test Result: `health` chưa được đo trong lúc request bị từ chối đang chạy, vì request đó kết thúc trước khi `health` được gửi
- Test Result: Đoạn cuối của pattern 11 trong `docs/architecture/backend.md` được sửa sau review vòng 5, theo yêu cầu của chủ dự án, nên chưa qua review
- Test Result: `apps/backend/tests/test_importer_cli.py:243`: test hai import cùng lúc bỏ qua lỗi khác `OperationalError`, nên một import chết vì lỗi khác vẫn qua
- Test Result: `apps/backend/tests/test_graphql_dish.py:274`: test đo thời gian dùng 22 tầng và hạn 2 s, nên máy nhanh gấp đôi có thể không phát hiện lỗi cũ quay lại
- Test Result: `apps/backend/tests/test_graphql_dish.py:34`: `UNREACHABLE_URL` bị lặp ở `test_dish_spice_level_migration.py:16`
- Test Result: `apps/backend/tests/test_importer_cli.py:122`: câu SQL tạo dữ liệu mẫu bị lặp ở `test_dish_spice_level_migration.py:44` và `:219`

## Cost

Sessions 2 · Turns 9 · Active time 7h 33m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 108 | 825,439 | 7,133,991 | 62,392 |
| `claude-sonnet-5-6` | 171 | 465,698 | 12,106,609 | 61,606 |
| `claude-opus-5-6`, subagents | 195 | 1,019,866 | 6,614,794 | 151,072 |
| `claude-sonnet-5-6`, subagents | 280 | 898,861 | 7,190,145 | 125,513 |
| Total | 754 | 3,209,864 | 33,045,539 | 400,583 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
- [Test report](test-report.md)
