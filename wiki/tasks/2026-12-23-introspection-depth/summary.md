# Summary of introspection-depth

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Kind `hotfix` · Risk `high`

## What changed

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

Cần đọc kỹ `apps/backend/app/graphql/schema.py`: extension dùng `context.schema._schema`, một thuộc tính riêng của Strawberry, nên một lần nâng Strawberry có thể làm nó hỏng.

## Why

Bất kỳ ai trên internet cũng làm backend ngừng trả lời được bằng một request nhỏ khoảng 1 KB, không cần tài khoản. Trong lúc đó mọi người dùng phải chờ, và health check của Render không nhận được trả lời.

## Acceptance criteria

- [x] AC1: With production settings, the reported request at 22 levels (842 bytes) and at 30 levels (1138 bytes) is refused with code `BAD_REQUEST` and no data within 1 second, and a `health` request sent while it runs returns `ok` within 1 second · Evidence: `live/nested-introspection-failure-2.log`, 0.003 s and 0.009 s, `health` 0.006 s and 0.008 s. Each request had already ended when `health` was sent 0.2 s later
- [x] AC2: A test sends the reported request over POST, GET, and WebSocket, fails before the fix, and passes after it · Evidence: `tests/test_introspection.py::test_nested_fragments_are_refused`, 3 cases, red run in `red.tsv`
- [x] AC3: With production settings, a schema request of 514 bytes that repeats aliases over 7 levels is refused the same way, within the same limits · Evidence: `live/aliased-introspection-failure-2.log`, 0.003 s, `health` 0.006 s, and `tests/test_introspection.py::test_repeated_aliases_are_refused`
- [x] AC4: With production settings, `health`, `appInfo`, and `__typename` return the same answers as before · Evidence: `tests/test_introspection.py::test_ordinary_queries_still_answer`, which runs without the variable
- [x] AC5: With the local and CI settings, the standard schema query still returns the schema, and type generation leaves no change in the generated files · Evidence: `tests/test_introspection.py::test_the_standard_introspection_query_answers_when_turned_on`, and `live/codegen-success-1.log`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 209 pass, 0 fail: backend 170, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-22T18:54:26Z, code không đổi từ đó
- Review 2 vòng: vòng 1 có 1 lỗi chặn và 2 lỗi nên sửa, đều đã sửa; vòng 2 không còn lỗi chặn

Phần chưa test nằm ở **Open items**.

## Evidence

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

## Merge danger

- `apps/frontend/codegen.ts:4`: đọc schema qua introspection từ backend của Compose, cần item 3 để chạy tiếp. Đã đọc code, chưa chạy codegen với thay đổi này
- `.github/workflows/ci.yml:38-42`: "Codegen drift" gọi `http://backend:8000/graphql` của Compose. Đã đọc code
- `apps/backend/app/main.py:20`: trang GraphiQL ở production không tải được docs, query thường vẫn chạy. Đã đọc code
- `render.yaml:9`: health check dùng `{ health }`, không phải introspection. Đã chạy thử `{ health __typename }` với luật mới
- `apps/frontend/src/`: web app không dùng introspection lúc chạy, theo tìm kiếm của agent điều tra

## Handover checklist

- [x] Acceptance criteria: 5 of 5, evidence above
- [x] Lint, type check, tests, build: the full check passed
- [x] Architecture, design system, API contract: `review.md` has no open 🔴 finding
- [x] Tests for new behavior: `apps/backend/tests/test_introspection.py`, 18 cases
- [x] Secrets: the diff holds no `.env` file and no key
- [x] Documentation: `docs/architecture/backend.md`, `docs/technical-design.md`, and `docs/deploy.md` are updated

## How to check

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- The tests of items 1 and 2 were both written and seen failing before the extension, because one extension makes both pass. Undo: none needed.
- The extension reads `GRAPHQL_INTROSPECTION` on each operation, so a test can change it without reloading the app. Undo: read it once at import in `schema.py`.
- The value must be exactly `on`. `ON` and ` on` keep introspection off, the safe side. Undo: normalize the value in `schema.py`.
- The Strawberry and graphql-core behavior was checked in the installed source, strawberry-graphql 0.339.1 and graphql-core 3.3.1, and not on their documentation sites.
- The local `backend` container was recreated with `docker compose up -d --wait backend`, so it has the new variable. Undo: revert `docker-compose.yml` and run it again.
- Fix round 1: the refusal rule runs alone in `on_validate` and stops at its first error, so a refused request skips every other rule. The answer now lists one refused field and "Too many validation errors" when a query has more. Undo: append the rule to `validation_rules` again in `schema.py`.
- Fix round 1: `MaxIntrospectionDepthRule` stays removed, because a `__schema` field under an ordinary field passes the refusal rule and would still reach it. `test_a_misplaced_schema_field_does_not_reach_the_slow_rule` covers this. Undo: none needed.

## Wiki updates

- Deferred, `wiki/operations/setup.md`, a new paragraph after the services table: "`docker-compose.yml` sets `GRAPHQL_INTROSPECTION` to `on` for the local and CI backend, because `npm run codegen` reads the schema through introspection. Without the value `on` the backend refuses introspection, which is what production does. Never set it on Render. Source: `docker-compose.yml`, `docs/deploy.md`"

## Rollback

Two-way. Revert commit của hotfix qua PR vào `dev`, rồi `dev` → `main` để Render deploy lại; không có thao tác với database. Khi revert, lỗ hổng mở lại.

## Deployment

- Biến môi trường mới `GRAPHQL_INTROSPECTION`: không đặt trên Render. `docker-compose.yml` đã đặt bằng `on` cho local và CI
- Máy local đang chạy cần `docker compose up -d --wait backend` để nhận biến mới, nếu không codegen sẽ bị từ chối
- Không có migration, không cài package mới

## After merge

1. Xác nhận trên Render dashboard rằng `GRAPHQL_INTROSPECTION` không được đặt.
2. Release `dev` lên `main`, vì chỉ khi đó production mới được bảo vệ. Bản release này mang theo cả `databaseReachable` chưa release.
3. Sau khi deploy, kiểm tra `{ health }` trả về `ok` và query nhỏ `{ __schema { queryType { name } } }` bị từ chối với `BAD_REQUEST`. Không gửi request gây nghẽn lên production.
4. Nếu `{ health }` hoặc web app lỗi sau khi deploy, rollback như trên. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Open items

- Danger: Before rollout, ask the user to decide on ordinary queries. `requirement.md` line 47 puts their limits out of scope, but round 1 measured an 825-byte query without introspection that held the event loop for 0.45 s, so production stays exposed to that effect after this hotfix. `plan.md` line 106 accepted the risk on a measurement of 0.33 s for 5.6 KB
- Danger: Before rollout, confirm in the Render dashboard that `GRAPHQL_INTROSPECTION` is not set, since the repository cannot show it
- Danger: Before rollout, release `dev` to `main`, since production is protected only then. That release also carries the unreleased `databaseReachable`
- Danger: Before rollout, after the deploy, check that `{ health }` answers and that the small query `{ __schema { queryType { name } } }` is refused. Never send a blocking request there, as C1 requires
- Danger: Before rollout, `wiki/SCOPE.md` does not record how a release reaches production, who watches it, and what triggers a rollback. `docs/deploy.md` covers only the release path
- Danger: `docs/architecture/backend.md:453` chưa nói rằng `__schema` đặt sai chỗ, ví dụ dưới `health`, không bị từ chối sớm và tốn như một query thường. Đây là gợi ý còn mở của review, không chặn
- Test Result: Chưa chạy bước "Codegen drift" trong CI, vì bước này chỉ chạy sau khi push. Codegen ở local không đổi file nào
- Test Result: Chưa chạy `python3 tests/test_ci_workflow.py` ở local, vì lệnh chưa được cấp quyền. CI chạy nó ở bước "Recorded commands"
- Test Result: `health` chưa được đo trong lúc request bị từ chối đang chạy, vì request đó kết thúc trước khi `health` được gửi

## Cost

Sessions 2 · Turns 3 · Active time 33m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 114 | 380,849 | 4,072,025 | 44,106 |
| `claude-opus-5-6`, subagents | 198 | 1,372,186 | 5,712,237 | 159,574 |
| Total | 312 | 1,753,035 | 9,784,262 | 203,680 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
- [Test report](test-report.md)
