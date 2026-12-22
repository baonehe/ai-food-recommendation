# Summary of database-reachability-query

> [!NOTE] Draft
> Created `2026-12-22` · Updated `2026-12-22` · Kind `observability` · Risk `high`

<!-- `baozi task-advance` writes the status line from state.yml, Merged once the
     PR is merged, which closes the task. Set Updated whenever this file
     changes. -->

## What changed
<!-- Two or three sentences for the reviewer on the approach, with the main
     technology or library and why it was chosen. One compact sketch may replace
     part of them when it helps: pseudocode, a call tree, a component tree, a
     file tree, Mermaid, or a diff of one of them. Then name the files or
     decisions a reviewer must read closely. For a debugged task, copy
     progress.md's Correct hypothesis line here. -->

Thêm field GraphQL public `databaseReachable: Boolean!`. Mỗi check mở một connection `psycopg` async riêng và chạy `select 1`; hết 8 giây thì đóng socket của connection, nên một pooler ngừng trả lời không làm field kẹt `false`. Cách dùng pool của app đã bị bỏ vì thread treo không được giải phóng.

```
is_reachable → semaphore (4 mỗi event loop) → database.ping (connection riêng)
                 hết 8 giây → disconnect (shutdown socket) | cancel khi còn đang connect
                 mọi lỗi → false + 1 dòng warning database.unreachable
```

Đọc kỹ `apps/backend/app/services/database_status.py` và `apps/backend/app/repositories/database.py`.

## Why
<!-- The requirement's problem in one to three sentences: who is affected and
     what happens if it stays unfixed. Add the task or ticket link when the
     requirement has one. -->

Trên bản deploy, chủ dự án không phân biệt được database chết với backend chết nếu không đọc log. Lần deploy đầu tiên sắp tới, và footer (SL2) sẽ dùng field này.

## Acceptance criteria
<!-- Every criterion from requirement.md, one line each, ticked, in the shape
     `- [x] AC<n>: <criterion> · Evidence: <test name, command output, or path>`.
     summary-check.sh refuses an id of requirement.md with no ticked line and
     Evidence. A requirement whose criteria have no ids is checked by the
     number of lines instead. -->

- [x] AC1: Database chạy, không token, trả `true` · Evidence: `apps/backend/tests/test_database_reachable.py::test_returns_true_without_a_token`, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-success-1.log`
- [x] AC2: Database dừng, treo, hoặc từ chối password thì trả `false` trong 10 giây, không có `errors`, `health` vẫn `ok` · Evidence: `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`, `apps/backend/tests/test_database_reachable.py::test_returns_false_then_true_again_after_a_proxy_stops_forwarding`
- [x] AC3: Token sai vẫn trả kết quả · Evidence: `apps/backend/tests/test_database_reachable.py::test_returns_true_with_a_wrong_token`, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-success-2.log`
- [x] AC4: Sai tên field trả `errors` · Evidence: `apps/backend/tests/test_database_reachable.py::test_a_misspelled_field_returns_errors`, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-failure-1.log`
- [x] AC5: 20 query đồng thời đều `true` · Evidence: `apps/backend/tests/test_database_reachable.py::test_returns_true_for_twenty_concurrent_queries`, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-success-4.log`
- [x] AC10: Mỗi lần `false` ghi một dòng warning chỉ có tên class · Evidence: `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`, `apps/backend/tests/test_database_reachable.py::test_a_timed_out_check_logs_one_line_and_no_database_address`

## Tests
<!-- The exact command run and its result, then what was not tested and why,
     or "Nothing left untested." -->

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 171 test
- lint: pass (ruff check, ruff format --check, mypy app, ESLint, Prettier, tsc --noEmit)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- full check reused: run at 2026-12-22T04:13:52Z

Chưa test: Supabase session pooler, Render, TLS.

## Evidence
<!-- Copy only the kinds test-report.md holds: Base run, Measurement with Before
     and After, Visual diff or a before-and-after screenshot pair, and Live
     check. Name the exact command or evidence path. Write None recorded when
     the report holds none of them. -->

Live check:

- `databaseReachable` success: pass, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-success-4.log`
- `databaseReachable` failure: pass, `wiki/tasks/2026-12-22-database-reachability-query/live/databaseReachable-failure-1.log`

## Merge danger
<!-- Copy plan.md's Blast radius word for word, including None. -->

None: chỉ thêm field và module mới, không đổi symbol, default hay cấu hình nào mà code khác đang dùng.

## Handover checklist
<!-- From the Handover checklist in TESTING.md, each ticked. -->

- [x] Acceptance criteria: AC1-AC5, AC10 có evidence ở trên
- [x] Lint, type check, tests, build: pass
- [x] Architecture, design system, API contract: review vòng 3 không còn 🔴 hay 🟡
- [x] Tests for new behavior: `test_database_reachable.py`
- [x] Secrets: final-check sạch phần secrets
- [x] Documentation: `docs/technical-design.md`, `docs/architecture/backend.md`

## How to check
<!-- summary:optional
     The line `summary-sections.sh --how-to-check <project-dir> <task>` prints,
     unchanged. It says what the reviewer does at this task's risk. An older
     summary.md without this section still passes summary-check.sh. It stays
     out of the PR body. -->

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking
<!-- The lines from Decisions made without asking in progress.md, or "None."
     when it holds none. -->

None.

## Wiki updates
<!-- Every patch applied, skipped, or deferred, or "none" if there were no
     gaps. Record skipped and deferred ones here so the next task can pick
     them up. -->

Deferred:

- `wiki/api/` chưa có: ghi `databaseReachable` là field public, trả `false` khi check lỗi hoặc quá 8 giây (`/baozi-wiki api common`)
- `wiki/operations/`: ghi log event `database.unreachable` và cách đọc nó (`/baozi-wiki operations`)

## Rollback
<!-- Open with One-way or Two-way, then copy the plan. A revert alone is
     two-way. A migration, deleted data, or a changed public contract is
     one-way. -->

Two-way. Revert commit; chưa có client nào gọi field này cho tới SL2.

## Deployment
<!-- What must happen for this to run: new environment variables, commands to
     run such as a migration or a package install, and their order. "None."
     when nothing is needed. -->

None.

## After merge
<!-- summary:optional
     What to do once the PR is merged, when the change goes out behind a flag
     or a staged rollout: the step that turns the flag on, the number to watch,
     the sign that means roll back, and the rollback steps, copied from
     plan.md's Rollout when it has one, else its Rollback and Risks, and from
     the Rollout review in review.md.
     Leave it empty when the change needs no follow-up after the merge. Baozi
     turns no flag on and rolls nothing back; this tells the people who do.
     /baozi-open-pr copies it under the Deployment heading of the PR.
     An older summary.md without this section still passes summary-check.sh. -->

- Sau deploy, gửi `{ databaseReachable }` tới URL Render và xác nhận `true`
- Kiểm tra giới hạn connection của Supabase pooler còn chỗ cho 4 connection check ngoài pool của app
- Ghi ai theo dõi release và dấu hiệu nào thì rollback; `wiki/SCOPE.md` chưa có mục này

## Open items
<!-- Every open item the handover step of /baozi-build found, one line each,
     in the shape
     `- Danger: <item>` for something that can break after the merge, or
     `- Test Result: <item>` for something not tested or not verified.
     "None." when there are none. summary-check.sh refuses any other shape. -->

- Danger: Before rollout, after the deploy, send `{ databaseReachable }` to the Render URL and confirm `true`, since the tests do not cover the Supabase session pooler or `sslmode=require`
- Danger: Before rollout, check that the session pooler's connection limit leaves room for up to 4 check connections beside the app's pool, since each check of this public field now opens its own connection
- Danger: Before rollout, record who watches a release and what triggers a rollback, since wiki/SCOPE.md has no `How a release reaches production, who watches it, and what triggers a rollback` section
- Danger: field public, không rate limit; mỗi check mở một connection mới, tối đa 4 cùng lúc, và khi bị gọi dồn dập có thể trả `false` dù database vẫn chạy
- Danger: connection check không đặt `statement_timeout` (`repositories/database.py:13`)
- Danger: `WeakKeyDictionary` không giải phóng entry của event loop đã đóng (`database_status.py:11`)
- Test Result: chưa thử trên Supabase session pooler, Render, TLS
- Test Result: AC2 và AC10 không được drive trên app đang chạy, chỉ có test
- Test Result: nhánh `shutdown` ném `OSError` chỉ được đọc code, test chỉ làm `os.dup` lỗi
- Test Result: tên test `..._hold_at_most_four_threads` đã lỗi thời

## Cost
<!-- summary:optional
     What `baozi task-cost . <task>` prints, unchanged: the sessions, turns,
     and active time of the task, and its tokens by model, the subagents apart.
     "Not recorded." when it exits 1. It stays out of the PR body.
     An older summary.md without this section still passes summary-check.sh. -->

Sessions 2 · Turns 6 · Active time 52m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-sonnet-5-6` | 199 | 328,885 | 9,932,449 | 83,931 |
| `claude-sonnet-5-6`, subagents | 180 | 647,839 | 3,873,708 | 121,631 |
| Total | 379 | 976,724 | 13,806,157 | 205,562 |

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
