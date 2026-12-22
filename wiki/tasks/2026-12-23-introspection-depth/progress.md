# Progress on introspection-depth

> [!SUCCESS] Complete
> Created `2026-12-23` · Updated `2026-12-23` · Started at `67416b6b87adb780c83b4b033749303cf5cebd17`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Viết test tái hiện: gửi request được báo ở 16 tầng qua POST, GET và WebSocket `graphql-transport-ws` khi không có `GRAPHQL_INTROSPECTION`, chờ `BAD_REQUEST` và không có data; rồi thêm extension trong `schema.py` để test qua. Cùng file có test giữ hành vi: `health`, `appInfo`, `__typename` không đổi, và query introspection chuẩn vẫn trả schema khi biến bằng `on` (AC1, AC2, AC4, AC5)
- [x] 2. Test request lặp alias, 2 alias qua 7 tầng, bị từ chối như trên; chỉ giá trị `on` mới bật introspection, còn biến rỗng, `off` hay giá trị lạ đều bị từ chối (AC3)
- [x] 3. Đặt `GRAPHQL_INTROSPECTION: "on"` cho service `backend` trong `docker-compose.yml`, để codegen ở local và CI vẫn đọc được schema (AC5). No test: chỉ là cấu hình, bước "Codegen drift" của CI kiểm tra
- [x] 4. Ghi vào pattern 11 của `docs/architecture/backend.md` rằng validate và execute query cũng chạy trên event loop, và ba extension của Strawberry không an toàn ở phiên bản này; thêm biến vào bảng Configuration của `docs/technical-design.md` và vào `docs/deploy.md`, với lưu ý không đặt trên Render (AC1). No test: chỉ là tài liệu

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- The tests of items 1 and 2 were both written and seen failing before the extension, because one extension makes both pass. Undo: none needed.
- The extension reads `GRAPHQL_INTROSPECTION` on each operation, so a test can change it without reloading the app. Undo: read it once at import in `schema.py`.
- The value must be exactly `on`. `ON` and ` on` keep introspection off, the safe side. Undo: normalize the value in `schema.py`.
- The Strawberry and graphql-core behavior was checked in the installed source, strawberry-graphql 0.339.1 and graphql-core 3.3.1, and not on their documentation sites.
- The local `backend` container was recreated with `docker compose up -d --wait backend`, so it has the new variable. Undo: revert `docker-compose.yml` and run it again.
- Fix round 1: the refusal rule runs alone in `on_validate` and stops at its first error, so a refused request skips every other rule. The answer now lists one refused field and "Too many validation errors" when a query has more. Undo: append the rule to `validation_rules` again in `schema.py`.
- Fix round 1: `MaxIntrospectionDepthRule` stays removed, because a `__schema` field under an ordinary field passes the refusal rule and would still reach it. `test_a_misplaced_schema_field_does_not_reach_the_slow_rule` covers this. Undo: none needed.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify skipped: 36 lines
- Codegen against the recreated Compose backend changed no file under `apps/frontend/src/gql`.

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
