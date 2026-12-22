# Pull request

## Issue

Bất kỳ ai trên internet cũng làm backend ngừng trả lời được bằng một request nhỏ khoảng 1 KB, không cần tài khoản. Trong lúc đó mọi người dùng phải chờ, và health check của Render không nhận được trả lời.

## Solution

Backend từ chối introspection với code `BAD_REQUEST`, trừ khi biến môi trường `GRAPHQL_INTROSPECTION` bằng đúng `on`. Một `SchemaExtension` của Strawberry, `IntrospectionOffByDefault`, chạy riêng luật từ chối trước mọi luật validation khác, và bỏ `MaxIntrospectionDepthRule`, luật gây ra lỗi. Cách này chặn được cả request fragment lồng nhau lẫn request lặp alias trên POST, GET và WebSocket mà không thêm dependency; `docker-compose.yml` bật biến cho local và CI để codegen vẫn đọc được schema.

```text
on_validate
├─ GRAPHQL_INTROSPECTION = on → chạy bộ luật mặc định như trước
└─ còn lại
   ├─ bỏ MaxIntrospectionDepthRule
   ├─ chạy riêng NoSchemaIntrospectionCustomRule, dừng ở lỗi đầu tiên
   ├─ có lỗi → BAD_REQUEST, bỏ qua các luật còn lại
   └─ không lỗi → chạy các luật còn lại như trước
```

Đã bỏ cách viết lại luật có ghi nhớ, vì request lặp alias vẫn chặn được backend. `DisableIntrospection` của Strawberry cũng không dùng được, vì nó giữ nguyên luật chậm.

Cần đọc kỹ `apps/backend/app/graphql/schema.py`: extension dùng `context.schema._schema`, một thuộc tính riêng của Strawberry, nên một lần nâng Strawberry có thể làm nó hỏng.

## Danger

Risk high.

- `apps/frontend/codegen.ts:4`: đọc schema qua introspection từ backend của Compose, cần item 3 để chạy tiếp. Đã đọc code, chưa chạy codegen với thay đổi này
- `.github/workflows/ci.yml:38-42`: "Codegen drift" gọi `http://backend:8000/graphql` của Compose. Đã đọc code
- `apps/backend/app/main.py:20`: trang GraphiQL ở production không tải được docs, query thường vẫn chạy. Đã đọc code
- `render.yaml:9`: health check dùng `{ health }`, không phải introspection. Đã chạy thử `{ health __typename }` với luật mới
- `apps/frontend/src/`: web app không dùng introspection lúc chạy, theo tìm kiếm của agent điều tra

Two-way. Revert commit của hotfix qua PR vào `dev`, rồi `dev` → `main` để Render deploy lại; không có thao tác với database. Khi revert, lỗ hổng mở lại.

- Before rollout, ask the user to decide on ordinary queries. `requirement.md` line 47 puts their limits out of scope, but round 1 measured an 825-byte query without introspection that held the event loop for 0.45 s, so production stays exposed to that effect after this hotfix. `plan.md` line 106 accepted the risk on a measurement of 0.33 s for 5.6 KB
- Before rollout, confirm in the Render dashboard that `GRAPHQL_INTROSPECTION` is not set, since the repository cannot show it
- Before rollout, release `dev` to `main`, since production is protected only then. That release also carries the unreleased `databaseReachable`
- Before rollout, after the deploy, check that `{ health }` answers and that the small query `{ __schema { queryType { name } } }` is refused. Never send a blocking request there, as C1 requires
- Before rollout, `wiki/SCOPE.md` does not record how a release reaches production, who watches it, and what triggers a rollback. `docs/deploy.md` covers only the release path
- `docs/architecture/backend.md:453` chưa nói rằng `__schema` đặt sai chỗ, ví dụ dưới `health`, không bị từ chối sớm và tốn như một query thường. Đây là gợi ý còn mở của review, không chặn

## Deployment

- Biến môi trường mới `GRAPHQL_INTROSPECTION`: không đặt trên Render. `docker-compose.yml` đã đặt bằng `on` cho local và CI
- Máy local đang chạy cần `docker compose up -d --wait backend` để nhận biến mới, nếu không codegen sẽ bị từ chối
- Không có migration, không cài package mới

After merge:

1. Xác nhận trên Render dashboard rằng `GRAPHQL_INTROSPECTION` không được đặt.
2. Release `dev` lên `main`, vì chỉ khi đó production mới được bảo vệ. Bản release này mang theo cả `databaseReachable` chưa release.
3. Sau khi deploy, kiểm tra `{ health }` trả về `ok` và query nhỏ `{ __schema { queryType { name } } }` bị từ chối với `BAD_REQUEST`. Không gửi request gây nghẽn lên production.
4. Nếu `{ health }` hoặc web app lỗi sau khi deploy, rollback như trên. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Test Result

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 209 pass, 0 fail: backend 170, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-22T18:54:26Z, code không đổi từ đó
- Review 2 vòng: vòng 1 có 1 lỗi chặn và 2 lỗi nên sửa, đều đã sửa; vòng 2 không còn lỗi chặn

Live check, trên uvicorn thật trong container local, không đặt `GRAPHQL_INTROSPECTION` như production:

| Request | Trước | Sau | `health` sau khi sửa |
| --- | --- | --- | --- |
| Fragment lồng 22 tầng, 842 byte | 4,151 s | 0,003 s | 0,006 s |
| Fragment lồng 30 tầng, 1138 byte | không gửi, vì 22 tầng đã fail | 0,009 s | 0,008 s |
| Lặp alias, 514 byte | 1,188 s | 0,003 s | 0,006 s |
| Alias xung đột, 1226 byte, do review tìm ra | khoảng 1,3 s, đo trong process | 0,006 s | 0,007 s |

Hai lượt còn lại chạy trên backend Compose, nơi biến bằng `on`:

- `codegen` success: pass, không đổi file nào trong `apps/frontend/src/gql`
- `ordinary-queries` success: pass, `health`, `appInfo` và `__typename` trả lời với status 200

Log nằm trong `wiki/tasks/2026-12-23-introspection-depth/live/`.

Chưa test hoặc chưa xác minh:

- Chưa chạy bước "Codegen drift" trong CI, vì bước này chỉ chạy sau khi push. Codegen ở local không đổi file nào
- Chưa chạy `python3 tests/test_ci_workflow.py` ở local, vì lệnh chưa được cấp quyền. CI chạy nó ở bước "Recorded commands"
- `health` chưa được đo trong lúc request bị từ chối đang chạy, vì request đó kết thúc trước khi `health` được gửi
