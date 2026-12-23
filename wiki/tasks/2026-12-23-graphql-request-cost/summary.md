# Summary of graphql-request-cost

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Kind `fix` · Risk `high`

## What changed

Mỗi yếu tố làm tăng chi phí của một request GraphQL nay có giới hạn riêng: 64 KB cho body POST và cho message WebSocket, 1.000 token, 100 phần cho cả query, và 5.000 lần so sánh field. Cách này chỉ dùng graphql-core, Strawberry, Starlette và Uvicorn đang cài, nên không thêm dependency và không cần cấu hình mới trên Render. Cách chỉ nhận query có sẵn trong danh sách đã bị bỏ, vì khi đó mỗi query mới phải deploy ở cả Vercel và Render theo đúng thứ tự.

Review tìm thêm chi phí ở phần báo lỗi, nên message bị cắt ở 1.000 ký tự trước khi graphql-core lưu lại, log chỉ ghi 300 ký tự, và lỗi không còn `locations`.

```text
request
├─ body POST quá 64 KB → HTTP 413; message WebSocket quá 64 KB → đóng kết nối
├─ on_parse: quá 1.000 token → BAD_REQUEST
└─ on_validate
   ├─ RequestLimit chạy riêng: quá 100 phần → BAD_REQUEST
   ├─ IntrospectionOffByDefault → như cũ
   └─ các luật còn lại
      ├─ ShortMessages cắt message của mọi luật ở 1.000 ký tự
      └─ FieldsCanBeMerged so sánh field tối đa 5.000 lần
```

Cần đọc kỹ:

- `apps/backend/app/graphql/schema.py`: thay hai biến toàn cục của graphql-core là `MAX_FIELD_COMPARISONS` và `stringify_value`, và thay `on_error` của validation context. Một lần nâng graphql-core có thể đổi tên chúng
- `apps/backend/app/main.py`: middleware giới hạn body nằm bên trong CORS, để lỗi 413 vẫn có header CORS
- `apps/backend/Dockerfile`: giới hạn WebSocket nằm trong lệnh khởi động, nên start command đặt riêng trên Render sẽ làm mất nó

## Why

Bất kỳ ai trên internet cũng làm backend ngừng trả lời khoảng nửa phút bằng một request 2,4 KB, không cần tài khoản. Trong lúc đó mọi người dùng phải chờ, và health check của Render không nhận được trả lời.

## Acceptance criteria

- [x] AC1: With production settings, each hostile request under **Test fixture** is refused within 1 second, and a `health` request sent while it runs returns `ok` within 1 second · Evidence: `live/request-cost-failure-3.log`, 15 of 15 expectations
- [x] AC2: A test sends requests at the accepted limits by POST, and each is answered or refused within 1 second. The shapes are nested inline fragments, fragment spreads, conflicting fields, argument values, and many operations. The test also sends the reported request over POST, GET, and WebSocket · Evidence: `test_a_request_at_the_limits_finishes_within_a_second`, `test_conflicting_fields_in_nested_inline_fragments_are_refused_within_a_second`
- [x] AC3: `live/measure.py`, run against the changed schema with introspection off, finds no request that takes 0.25 seconds on the development machine. It times parsing, checking, answering, and logging of its designed shapes and of at least 1,000 random ones, each padded to 65,536 characters · Evidence: `live/request-measure-success-2.log`, 594 designed and 11,688 random shapes, the slowest in 0.069 s
- [x] AC4: A query is refused with `BAD_REQUEST` and no data when it exceeds 1,000 tokens, or when its parts together exceed 100. A part is a field, a fragment spread, an inline fragment, an argument, a list or object literal, or an item in one. A part inside a fragment counts once, and a plain value such as `"1"` is no part of its own. A query of 100 plain fields is still answered, and 101 plain fields get the same message as today · Evidence: `test_a_request_over_a_limit_is_refused`, `test_a_request_with_100_fields_is_answered`, `test_a_request_with_more_than_100_fields_is_refused`
- [x] AC5: A POST body over 65,536 bytes is refused with HTTP status 413, a WebSocket message over 65,536 bytes closes that connection, and `health` still returns `ok` within 1 second · Evidence: `test_a_body_over_64_kb_is_refused`, `live/websocket-limit-failure-1.log`, 9 of 9 expectations
- [x] AC6: `AppInfo`, `DatabaseStatus`, and `dish(id)` return the same data and error codes as before · Evidence: `live/request-cost-success-2.log`, `test_graphql_dish.py`, `test_app_info.py`, `test_database_reachable.py`
- [x] AC7: With `GRAPHQL_INTROSPECTION` set to `on`, the standard schema query returns the schema, and type generation leaves no change in the generated files · Evidence: `test_the_standard_introspection_query_answers_when_turned_on`, `live/codegen-success-2.log`
- [x] AC8: Each error of a request writes at most 300 characters of its message to the log and no excerpt of the query, and an unexpected failure in a resolver still writes its traceback · Evidence: `test_the_error_log_is_short_and_keeps_tracebacks`, `test_a_resolver_that_recurses_without_end_keeps_its_traceback`
- [x] AC9: An error keeps its message, code, and path in the reply, and no longer holds `locations`, the line and column in the query. A syntax error may keep them · Evidence: `test_an_error_holds_no_locations`. A message over 1,000 characters is cut, see **Decisions made without asking**

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 323 pass, 0 fail: backend 284, frontend 39
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded, vì `mypy` và `tsc` đã nằm trong lệnh lint
- build: pass (`docker compose exec -T frontend npm run build`)
- Full check chạy lúc 2026-12-23T04:17:54Z, code không đổi từ đó
- Review 4 vòng: 2 lỗi chặn và 5 lỗi nên sửa đều đã sửa, còn 3 gợi ý

Phần chưa test nằm ở **Open items**.

## Evidence

Base run: `Failed 23`, là số test mới hoặc đã đổi bị fail khi chạy trên commit gốc.

Live check, trên uvicorn thật ở `127.0.0.1` trong container local, không đặt `GRAPHQL_INTROSPECTION` như production, trừ lượt đọc schema và codegen:

- `request-cost` failure: pass, 15 trên 15 điều kiện, trước khi sửa thì fail, xem bảng dưới
- `request-cost` success: pass, 5 trên 5, gồm query của app và query đọc schema
- `request-measure` success: pass, 594 dạng thiết kế và 11.688 dạng ngẫu nhiên, chậm nhất 0,069 s so với hạn 0,25 s
- `websocket-limit` success: pass, message 65.536 byte được trả lời
- `websocket-limit` failure: pass, message 65.537 byte bị đóng kết nối với code 1009, body POST 65.537 byte nhận 413, và `health` vẫn trả lời
- `codegen` success: pass, không đổi file nào trong `apps/frontend/src/gql`

| Request | Kích thước | Trước | Sau |
| --- | --- | --- | --- |
| 98 field xung đột trong 99 tầng `... { }` | 2.442 byte | 29,656 s | 0,007 s |
| 334 fragment không tồn tại trong 99 tầng | 3.357 byte | 2,897 s | 0,010 s |
| 100 field, mỗi field 100 argument | 59.803 byte | 4,548 s | 0,005 s |
| 50 field, mỗi field 100 phần tử, trong 40 tầng | 11.024 byte | 20,887 s | 0,008 s |
| 98 field xung đột sau 62.400 dấu xuống dòng | 64.050 byte | 34,272 s | 0,002 s |

Log nằm trong `wiki/tasks/2026-12-23-graphql-request-cost/live/`.

## Merge danger

- `apps/frontend/src/lib/graphql-client.ts:33-34` reads only `errors[0].extensions.code`, so the missing `locations` do not reach it. Checked by reading
- Type generation: its largest schema query counts 89 of the 100 parts and 191 of the 1,000 tokens. Checked by running graphql-js in the frontend container
- `render.yaml:9` sends a GET query with one field. Checked by reading
- `apps/backend/tests/test_graphql_dish.py` sends 100 equal fields, which need 4,950 of the 5,000 comparisons, and a 10,000-character id. Checked by reading, and the full suite runs it
- `apps/backend/tests/test_dish_spice_level_migration.py:181` runs the start command of the image with a stub that ignores flags. Checked by reading

## Handover checklist

- [x] Acceptance criteria: 9 of 9, evidence above
- [x] Lint, type check, tests, build: the full check passed
- [x] Architecture, design system, API contract: `review.md` has no open 🔴 finding
- [x] Tests for new behavior: `test_graphql_request_cost.py`, `test_introspection.py`, and `tests/test_ci_workflow.py`
- [x] Secrets: the diff holds no `.env` file and no key
- [x] Documentation: `docs/technical-design.md` and `docs/architecture/backend.md` state the limits. One row of the second is too broad, see **Open items**

## How to check

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- Each argument value is printed once per value, through an `lru_cache` of 100 entries on `stringify_value` of graphql-core. The planned limits alone let a POST body under 64 KB hold the event loop for 5.19 s: 12 equal fields with 2,600 `é` each, inside 75 inline fragments. The rule that compares fields prints both values again at each comparison, and the plan measured only texts of the letter `s`. With the cache the same shape takes 0.05 s, and no limit of the contract changes. To undo it, delete the assignment in `schema.py`. `test_long_texts_in_repeated_fields_finish_within_a_second` then fails
- The separate limit of 100 aliases is gone, because each alias is on a field and the limit of 100 fields already covers it. A request with 101 aliases now says "101 fields found" in place of "101 aliases found". To undo it, count aliases again in `RequestLimit`
- `test_conflicting_aliases_are_refused_before_they_are_compared` counts two errors, where the plan says one. The second one, "Too many validation errors", has no location, so the old count of locations left it out
- The body limit is `RequestBodyLimitMiddleware` of Starlette 1.10.0, the installed version, added inside the CORS middleware so that a 413 keeps the CORS headers. Checked by reading the installed source, not the online documentation
- `live/measure.py` got the presets `app-rule` and `app`, the shapes `pairs`, `texts`, and `subselections`, and random texts of `é`, so that it measures the app's own schema and the costs found during the build and the review
- An error message in the reply is cut at 1,000 characters, which narrows AC9 for messages longer than that. The review found a 39 MB reply to a 64 KB request. The longest message of the app's own code has 20 characters. To undo it, remove the slice in `CodedErrors`
- A `RecursionError` with no path, which comes from reading or checking a query nested too deep, is logged without its traceback. A resolver's error has a path and keeps its traceback, so AC8 holds in full. To undo it, pass `cause` as `exc_info` in `ShortErrorLog`
- `ShortMessages` cuts the message of every validation rule at 1,000 characters before graphql-core stores it, because the full messages of one 64 KB request kept 34 MB in memory until the garbage collector ran, and 7 MB with a long operation name and many variables. It wraps `on_error` of the validation context, where the review proposed a patch of `ASTValidationRule`, because some rules skip that class and a patch would cover the whole process. To undo it, take it out of `RequestLimitFirst`. `test_long_error_messages_do_not_stay_in_memory` then fails

## Wiki updates

None. No wiki page contradicts the change, and `baozi wiki-pointer-check` found no broken pointer.

## Rollback

Two-way. Revert the commits. No data and no stored state change, and no client depends on the refusals.

## Deployment

- Không có biến môi trường mới, không có migration, không cài package mới
- Máy local đang chạy cần `docker compose up -d backend` để container nhận giới hạn WebSocket

## After merge

1. Trước khi release `dev` lên `main`, xác nhận trên Render dashboard rằng không có start command nào ghi đè `CMD` của image, và `GRAPHQL_INTROSPECTION` không đặt là `on`.
2. Release `dev` lên `main`, vì chỉ khi đó production mới được bảo vệ.
3. Sau khi deploy, kiểm tra `{ health }` trả về `ok` và các query của web app vẫn chạy. Không gửi request gây nghẽn lên production.
4. Nếu `health` hoặc web app lỗi sau khi deploy, rollback như trên. `wiki/SCOPE.md` chưa ghi ai theo dõi release và dấu hiệu nào thì rollback.

## Open items

- Danger: Nhánh này còn chứa task dish-spice-level chưa có trong `dev`, nên PR vào `dev` mang theo cả hai, gồm cả migration một chiều `0003`
- Danger: Không có giới hạn số request của mỗi client, nên nhiều request rẻ gửi cùng lúc vẫn làm chậm backend. Requirement để phần này ngoài phạm vi
- Danger: Before rollout, record how a release reaches production, who watches it, and what triggers a rollback in `wiki/SCOPE.md`, which has no such section
- Danger: Before rollout, confirm in the Render dashboard that no start command overrides the image's `CMD`, because an override would drop the WebSocket limit, and that `GRAPHQL_INTROSPECTION` is not set to `on` there
- Danger: Before rollout, after the deploy, check `health` and the app's own queries on Render, and send no hostile request there, as C1 requires
- Danger: `apps/backend/app/graphql/schema.py:68`: `lru_cache` giữ 100 giá trị argument gần nhất sau khi request kết thúc, ước tính 20 đến 45 MB khi xấu nhất. Gợi ý của review
- Danger: `apps/backend/app/graphql/schema.py:279`: lỗi resolver chủ động trả về, như `Invalid key`, vẫn ghi traceback, nên request 1,2 KB ghi được 47 KB log. Code cũ cũng vậy. Gợi ý của review
- Danger: `docs/architecture/backend.md:470`: dòng về `RecursionError` nói quá rộng, vì body JSON lồng quá sâu vẫn ghi traceback 7,5 KB và trả HTTP 500. Code cũ cũng vậy. Gợi ý của review
- Test Result: Chưa đo tốc độ và bộ nhớ của server production trên Render. Mọi số đo đều từ máy development
- Test Result: `python3 tests/test_ci_workflow.py` pass trước vòng review nhưng chưa chạy lại, vì lệnh chưa được cấp quyền. Các file nó đọc không đổi từ đó, và CI cũng chạy nó
- Test Result: Live check chỉ gọi `dish` với id không tồn tại. Trường hợp có dữ liệu do `test_graphql_dish.py` kiểm tra
- Test Result: Chưa chạy bước "Codegen drift" trong CI, vì bước này chỉ chạy sau khi push. Codegen ở local không đổi file nào

## Cost

Sessions 2 · Turns 2 · Active time 1h 46m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 184 | 1,220,798 | 11,432,806 | 104,018 |
| `claude-opus-5-6`, subagents | 380 | 2,537,205 | 12,095,831 | 289,346 |
| Total | 564 | 3,758,003 | 23,528,637 | 393,364 |

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
- [Test report](test-report.md)
