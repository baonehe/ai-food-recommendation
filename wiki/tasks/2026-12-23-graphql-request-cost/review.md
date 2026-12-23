# Review of graphql-request-cost

> [!SUCCESS] Cleared
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `4` · Commit `52b351f9cf7d9e8a5deba38ecc0aa3e1751ba91a` · Tree `7270d5cd808796582e03af24019293430acdbf30`

<!-- `baozi task-advance` writes the status line from state.yml, Cleared once no
     🔴 below is unticked. review-gate.sh reads the checkboxes, not that line.
     Set Updated on rewrite.
     Reviewer names the agent that wrote this review, baozi-code-reviewer when
     /baozi-review dispatched it. Only a task:n-a review says none.
     Round counts the /baozi-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran. Tree is the working tree as it stood then, from
     review-delta.sh --snapshot, and the next round diffs from it, so
     uncommitted fixes do not stay in every later delta. A review.md with
     no Tree diffs from Commit. -->

## 🔴 Blocking
<!-- Must be fixed before the handover step of /baozi-build. One task-list
     item per finding, each starting with the domain in parentheses, then
     file:line, e.g.
     `- [ ] (security-review) file:line: finding`. Tick to
     `- [x] (security-review) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     source that raised the finding, one of code-review, security-review,
     spec, and standards, and /baozi-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

- [x] (code-review) apps/backend/app/graphql/schema.py:133: `no_location: True` makes two selection sets with the same text equal, and `OverlappingFieldsCanBeMergedRule` caches the fields of a selection set by that equality without its parent type, so a set first seen under one type is checked as that type everywhere. Run in process, with introspection on the valid query `{ __schema { queryType { name } types { fields { name } fields { name isDeprecated } } } }` is refused with "they return conflicting types", and with it off `{ appInfo { x: __typename } appInfo { x: __typename } a: dish(id: "1") { x: __typename } a: dish(id: "1") { x: name } }` passes validation, so `name` would be dropped without an error for a dish that exists. With locations kept, the first is answered and the second refused, as before this change. Object types are enough, so the first line under Noticed in `progress.md`, which says it needs an interface or a union, is wrong; fix: give the rule a `cached_fields_and_fragment_spreads` keyed by the identity of the selection set, and test both queries. Tried in process, it corrects both and needs no locations · fixed in round 1 · raised in round 1
- [x] (spec) apps/backend/app/graphql/schema.py:61: the comparison budget does not bound the cost of one comparison, because graphql-core hashes both sub-selections again each time and directives inside them are no counted part, so an anonymous 1.1 KB request within every limit holds the event loop for 0.45 s on the development machine, over the 0.25 s of AC3 (requirement.md:45) that K3 (requirement.md:67) accepts as the margin for a slower production server. The shape is 3 equal fields nested 14 deep, with 116 `@a` on each innermost field, inside 56 levels of `... { }`. `live/measure.py` has no directives inside a sub-selection, and docs/architecture/backend.md:470 states the bound as met; fix: the same identity key as in the finding on line 133, which cut this shape to 0.03 s, then add it to `live/measure.py` and to `AT_THE_LIMITS` in the tests · also raised by code-review · fixed in round 1 · raised in round 1

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (code-review) apps/backend/app/graphql/schema.py:77: an error message in the reply has no length limit and repeats the full field names for each conflict, so an anonymous 64 KB request with 8 fields per side of about 4,000 characters each, inside 77 inline fragments, gets a 39 MB reply, takes 0.19 to 0.25 s, and raises the peak memory of the process from 80 MB to 231 MB, and a few at once could exhaust a small instance. The old budget allowed this too; fix: cut the message in `anonymise_error` to a fixed length well above any real message, and record that length beside AC9, which says an error keeps its message · fixed in round 1 · raised in round 1
- [x] (code-review) apps/backend/app/graphql/schema.py:236: the 300-character limit covers the message but not the traceback, and a deeply nested query raises `RecursionError` in the parser before the token limit applies, so an anonymous 513-byte `{a{a{a…` writes 150 KB to the log and an 825-byte nested list writes 192 KB, which is the log flood that item 3 of the plan set out to stop. The old log did this too; fix: pass no `exc_info` when `original_error` is a `RecursionError`, and keep it for every other exception · fixed in round 1 · raised in round 1
- [x] (code-review) apps/backend/app/graphql/schema.py:83: the cut at 1,000 characters shortens the reply, but graphql-core has already built every conflict message in full and the process keeps them until the garbage collector runs, so the request of `test_a_long_error_message_is_cut_in_the_reply`, sent again and again in process, raised the memory from about 61 MB to 410 MB within 60 requests, and to 228 MB in a second run of 300. The old code built the same messages, so this is the part of the round 1 finding on memory that the cut leaves open; fix: override `report_error` in `FieldsCanBeMerged` to pass on a new `GraphQLError` whose message is already cut at `MAX_MESSAGE_CHARACTERS`. Tried in process, memory then stayed at 73 MB over 300 requests · fixed in round 2 · raised in round 2
- [x] (spec) apps/backend/app/graphql/schema.py:263: the check drops the traceback of every `RecursionError`, not only one from reading or checking a query, so a resolver that recurses without end logs only "maximum recursion depth exceeded" with nothing to find it by, while AC8 (requirement.md:50) says "an unexpected failure in a resolver still writes its traceback". Run in process with `get_schema_version` calling itself, the log held no traceback. No resolver recurses today; fix: drop the traceback only when `error.path is None` as well, because the error of a resolver had the path `['appInfo']` and the error of a query nested too deep had none · fixed in round 2 · raised in round 2
- [x] (code-review) apps/backend/app/graphql/schema.py:141-142: the new cut covers only the rule that compares fields, while the rules for undefined and unused variables also repeat the full operation name in each error, so an anonymous 60 KB `query <60,000 letters> { appMeta(key: [$a $a …]) }` with 96 undefined variables, within every limit, keeps 6.8 MB until the garbage collector runs. Sent 300 times in process it raised the memory from 79 MB to 282 MB, and 190 unused variables raised it to 157 MB, while the fixed conflict request stayed at 92 MB. The old code did this too; fix: move the override from `FieldsCanBeMerged` to `ASTValidationRule.report_error`, the base of every rule, and add this query to `test_long_error_messages_do_not_stay_in_memory`. Tried in process, the three requests then stayed at 83, 87, and 93 MB · fixed in round 3 · raised in round 3

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/backend/app/graphql/schema.py:68: the `lru_cache` belongs to the process, so the last 100 argument values of anonymous requests and their printed text stay in memory after the requests end, an estimated 20 to 45 MB at worst; fix: clear the cache after the `yield` in `RequestLimitFirst.on_validate` · raised in round 1
- [ ] (code-review) apps/backend/app/graphql/schema.py:279: an error a resolver raises on purpose, such as `Invalid key` or `Dish not found`, still logs a traceback, so 50 aliases of `appMeta(key: "!")` in 1.2 KB write 50 tracebacks and 47 KB to the log, measured in process. AC8 asks for a traceback only for an unexpected failure, and the old log did this too; fix: pass no `exc_info` when `cause` is a `GraphQLError` · raised in round 3
- [ ] (code-review) docs/architecture/backend.md:470: the row says a `RecursionError` outside a resolver writes no traceback, but one from reading the JSON body does, because it is raised before the schema runs. In process, a POST body of 10,000 `[` raised it through the app with a 7.5 KB traceback, and the client gets HTTP 500, while one of 3,000 gets 400. The old code did this too; fix: limit the row to a `RecursionError` from reading or checking the query · raised in round 3

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-wiki command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

- api/common/authorization.md → /baozi-wiki api common
- api/common/authentication.md → /baozi-wiki api common
- api/common/conventions.md → /baozi-wiki api common

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- the speed and the memory limit of the production server on Render, which no measurement covers
- denial of service in the security review, because the `security-review` skill leaves that class out. That skill ran no code either. The evidence on cost comes from the measurements of this round
- `python3 tests/test_ci_workflow.py`, which the permission prompt refused in earlier rounds and this round did not try again. The fix does not touch the files it reads
- the full backend suite, the frontend suite, and type generation, which this round did not run. It ran three backend test files, 110 tests, and all passed
- the WebSocket message limit on a running server, which round 1 checked and the fix does not touch

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: `render.yaml` builds `apps/backend/Dockerfile` and sets no start command of its own, and line 22 of that file still holds `--ws-max-size 65536`, so the WebSocket limit reaches production with no new setting.
- Evidence: in round 1, on a temporary local Uvicorn with `--ws-max-size 65536`, a message of 65,536 bytes was answered, one of 65,537 closed the connection with code 1009, and `health` answered right after.
- Evidence: in this round `live/probe.py failure` held 15 of 15 expectations and `live/probe.py success` 5 of 5, on temporary local backends.
- Evidence: in this round `live/measure.py` timed 594 designed and 2,784 random shapes against the app's schema, the slowest 0.075 s, under the 0.25 s of AC3.
- Evidence: in this round, in process, `ShortMessages` cut the memory one request keeps from 34.2 to 0.7 MB for conflicting fields, from 6.6 to 0.6 MB for undefined variables, and from 6.7 to 0.8 MB for unused variables. Sent 300 times each, the three raised the memory of the process by at most 9 MB, and 12 other queries got the same reply with and without the rule.
- Evidence: the change stores no data, so reverting the commits is the whole rollback, as `plan.md` says.
- Before rollout: record how a release reaches production, who watches it, and what triggers a rollback in `wiki/SCOPE.md`, which has no such section.
- Before rollout: confirm in the Render dashboard that no start command overrides the image's `CMD`, because an override would drop the WebSocket limit, and that `GRAPHQL_INTROSPECTION` is not set to `on` there.
- Before rollout: after the deploy, check `health` and the app's own queries on Render, and send no hostile request there, as C1 requires.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
