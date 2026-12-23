# Pull request

## Issue

Sản phẩm chưa biết món nào cay. Chủ dự án cần khai báo mức cay trong file import, và API client cần đọc được mức đó, trước khi làm sạch dữ liệu thật, để file chỉ phải chuẩn bị một lần. Nguồn: `wiki/specs/dish-spice-level.md`, slice SL1.

## Solution

Mỗi món có thêm mức cay từ 0 đến 3 trong cột `dishes.spice_level`. Migration `0003` thêm cột và gán mức cho món đã lưu trong cùng một transaction, khớp chữ `cay` hoặc `ớt` trong tên bằng `re` và `unicodedata` của Python, vì cách này không phụ thuộc collation của database production. File import bắt buộc có cột `do_cay`, và field GraphQL mới `dish(id)` trả về id, tên và mức cay của một món.

Review còn tìm ra request nhỏ có thể làm nghẽn backend, nên schema có thêm `RequestLimit`: mỗi request tối đa 100 alias và 100 field, kiểm tra trước mọi luật validation khác. Giới hạn này chưa chặn hết các dạng request gây nghẽn, xem **Danger**.

```text
on_validate
├─ RequestLimitFirst → chạy riêng RequestLimit
│  └─ quá 100 alias hoặc 100 field → BAD_REQUEST, bỏ qua các luật còn lại
├─ IntrospectionOffByDefault → như trên dev
└─ các luật còn lại, rồi mới đọc database
```

Đã bỏ cách khớp tên bằng SQL, vì kết quả sẽ phụ thuộc collation của production, mà dự án chưa ghi lại collation đó. `MaxAliasesLimiter` của Strawberry cũng không dùng được, vì nó đi lại mọi fragment ở mỗi lần spread nên tự gây nghẽn.

Cần đọc kỹ:

- `apps/backend/alembic/versions/0003_add_dish_spice_level.py`: migration một chiều, chạy khi container khởi động
- `apps/backend/app/graphql/schema.py`: `dish` là field public cho đến M3, và `RequestLimit` áp dụng cho toàn bộ API
- `apps/backend/app/repositories/catalog.py`: `write_catalog` ghi mức cay cả khi thêm mới và khi cập nhật

## Danger

Risk high.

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

One-way. Once `0003` has run in production, do not revert the whole merge and do not redeploy an older image. Both lack the file `0003` while the database records that revision, so `alembic upgrade head` stops with `Can't locate revision identified by '0003'` and the backend does not start. This was read in the source of Alembic 1.20.1, and not run.

- To undo the code, revert only the application code and keep `0003_add_dish_spice_level.py`. The reverted backend then starts, since it never reads `dishes`. A client that already uses `dish` loses the field, and the reverted import command is refused, because the column is required.
- To undo the schema, or to let the older import command write again, add a forward migration `0004`. Dropping the column loses every imported level, which then comes back only from the import file or from the matching rule.

Còn mở:

- Một request nhỏ, không cần tài khoản, vẫn làm backend ngừng trả lời được. Request 2,4 KB lồng nhiều tầng `... { }` giữ event loop 22 s khi đo trong process. Điểm yếu này đã có trên `dev`. Chủ dự án chấp nhận ở task này và sẽ sửa cả nhóm trong task riêng, trước khi release `dev` lên `main`. Task đó chưa được tạo
- Before rollout, confirm in the Render dashboard that `GRAPHQL_INTROSPECTION` is not set, since the value `on` reopens the stall of round 3
- Before rollout, wiki/SCOPE.md has no section on how a release reaches production, who watches it, and what triggers a rollback; record the last two, since docs/deploy.md covers only the first
- Before rollout, plan to recover by a forward fix that keeps `0003`, never by Render's rollback or a revert of the merge, because an older image cannot start once the database records `0003` (plan.md, Rollback, read in Alembic's source and not run); docs/deploy.md does not say this
- Before rollout, watch the deploy until the new version is healthy, since an older instance still serving after a failure past the migration would not start again after a restart
- Before rollout, confirm a Supabase backup can be restored, the recovery wiki/CONVENTIONS.md names, and that production holds no dish, which rests on the owner's answer and was not counted
- Before rollout, add `do_cay` to the owner's import file before the next import, since a 15-column file is refused
- `apps/backend/app/graphql/schema.py:186`: mỗi lần `dish` trả về `NOT_FOUND` có thể ghi một log lỗi kèm traceback, nên người dò id có thể che mất lỗi thật. Gợi ý của review, chưa xác nhận trong log server

## Deployment

- Migration `0003` tự chạy khi container backend khởi động, cả ở local lẫn trên Render. Không chạy tay trên production
- Không có biến môi trường mới, không cài package mới
- File import phải có cột `do_cay`, nếu không sẽ bị từ chối

After merge:

1. Làm xong task chặn các request gây nghẽn validation trước khi release `dev` lên `main`.
2. Trước khi release, xác nhận production chưa có món nào, backup Supabase khôi phục được, và `GRAPHQL_INTROSPECTION` không được đặt trên Render.
3. Theo dõi lần deploy cho đến khi bản mới healthy. Nếu bản mới lỗi sau khi `0003` đã chạy, bản cũ sẽ không khởi động lại được. Khi đó sửa tiếp bằng một commit mới giữ nguyên `0003`, không dùng nút rollback của Render.
4. Sau khi deploy, kiểm tra `{ health }` trả về `ok` và `dish(id: "abc")` trả về `BAD_REQUEST`.
5. Thêm cột `do_cay` vào file dữ liệu trước lần import tiếp theo.
6. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 272 pass, 0 fail: backend 233, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-22T20:10:53Z, code không đổi từ đó
- Review 5 vòng: lỗi chặn và lỗi nên sửa đều đã sửa, trừ một lỗi nên sửa mà chủ dự án chấp nhận và tách thành task riêng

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

Chưa test hoặc chưa xác minh:

- Chưa chạy bước "Codegen drift" trong CI, vì bước này chỉ chạy sau khi push. Codegen ở local không đổi file nào
- Chưa đo request gây nghẽn còn lại trên server thật, chỉ đo trong process
- `health` chưa được đo trong lúc request bị từ chối đang chạy, vì request đó kết thúc trước khi `health` được gửi
- Đoạn cuối của pattern 11 trong `docs/architecture/backend.md` được sửa sau review vòng 5, theo yêu cầu của chủ dự án, nên chưa qua review
- `apps/backend/tests/test_importer_cli.py:243`: test hai import cùng lúc bỏ qua lỗi khác `OperationalError`, nên một import chết vì lỗi khác vẫn qua
- `apps/backend/tests/test_graphql_dish.py:274`: test đo thời gian dùng 22 tầng và hạn 2 s, nên máy nhanh gấp đôi có thể không phát hiện lỗi cũ quay lại
- `apps/backend/tests/test_graphql_dish.py:34`: `UNREACHABLE_URL` bị lặp ở `test_dish_spice_level_migration.py:16`
- `apps/backend/tests/test_importer_cli.py:122`: câu SQL tạo dữ liệu mẫu bị lặp ở `test_dish_spice_level_migration.py:44` và `:219`
