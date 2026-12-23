# Progress on graphql-request-cost

> [!SUCCESS] Complete
> Created `2026-12-23` · Updated `2026-12-23` · Started at `52b351f9cf7d9e8a5deba38ecc0aa3e1751ba91a`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. `RequestLimit` counts fields, fragment spreads, inline fragments, arguments, and the parts of list and object literals together, up to 100, and the comparison budget is 5,000. Tests: each shape over the limit is refused before the fields are compared, and shapes at the limit finish within 1 second. The message for more than 100 fields stays as it is. Tests that already pass, kept beside it: 100 plain fields, the app's queries, and the standard schema query with introspection on (AC1, AC2, AC3, AC4, AC6, AC7)
- [x] 2. A query over 1,000 tokens is refused while it is parsed, and parsing keeps no locations. Tests: 1,001 tokens are refused, the reported request over POST, GET, and WebSocket finishes within 1 second, and a refusal padded with line breaks to 64 KB does too. `test_conflicting_aliases_are_refused_before_they_are_compared` counts errors instead of locations (AC1, AC2, AC3, AC4, AC9)
- [x] 3. The error log writes at most 300 characters of the message, and keeps the traceback of an unexpected error. Test: a conflicting query and a failing resolver, both read from the captured log (AC8)
- [x] 4. A POST body over 64 KB gets HTTP status 413 before its JSON is read, with the CORS headers. Test: a body of 65,536 bytes is answered and one of 65,537 is refused (AC5)
- [x] 5. Uvicorn closes a WebSocket connection on a message over 64 KB, set by `--ws-max-size 65536` in both start commands. Test: both commands hold the flag. The live drive sends the message (AC5)
- [x] 6. The two documents state the limits, the reason for each, and that a new kind of cost needs a new measurement. No test: documentation only (AC4)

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

- Each argument value is printed once per value, through an `lru_cache` of 100 entries on `stringify_value` of graphql-core. The planned limits alone let a POST body under 64 KB hold the event loop for 5.19 s: 12 equal fields with 2,600 `é` each, inside 75 inline fragments. The rule that compares fields prints both values again at each comparison, and the plan measured only texts of the letter `s`. With the cache the same shape takes 0.05 s, and no limit of the contract changes. To undo it, delete the assignment in `schema.py`. `test_long_texts_in_repeated_fields_finish_within_a_second` then fails
- The separate limit of 100 aliases is gone, because each alias is on a field and the limit of 100 fields already covers it. A request with 101 aliases now says "101 fields found" in place of "101 aliases found". To undo it, count aliases again in `RequestLimit`
- `test_conflicting_aliases_are_refused_before_they_are_compared` counts two errors, where the plan says one. The second one, "Too many validation errors", has no location, so the old count of locations left it out
- The body limit is `RequestBodyLimitMiddleware` of Starlette 1.10.0, the installed version, added inside the CORS middleware so that a 413 keeps the CORS headers. Checked by reading the installed source, not the online documentation
- `live/measure.py` got the presets `app-rule` and `app`, the shapes `pairs`, `texts`, and `subselections`, and random texts of `é`, so that it measures the app's own schema and the costs found during the build and the review
- An error message in the reply is cut at 1,000 characters, which narrows AC9 for messages longer than that. The review found a 39 MB reply to a 64 KB request. The longest message of the app's own code has 20 characters. To undo it, remove the slice in `CodedErrors`
- A `RecursionError` with no path, which comes from reading or checking a query nested too deep, is logged without its traceback. A resolver's error has a path and keeps its traceback, so AC8 holds in full. To undo it, pass `cause` as `exc_info` in `ShortErrorLog`
- `ShortMessages` cuts the message of every validation rule at 1,000 characters before graphql-core stores it, because the full messages of one 64 KB request kept 34 MB in memory until the garbage collector ran, and 7 MB with a long operation name and many variables. It wraps `on_error` of the validation context, where the review proposed a patch of `ASTValidationRule`, because some rules skip that class and a patch would cover the whole process. To undo it, take it out of `RequestLimitFirst`. `test_long_error_messages_do_not_stay_in_memory` then fails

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

- A query whose fragments refer to each other in long cycles overflows the rule that compares fields, and the reply then says "maximum recursion depth exceeded" with no code. The old code did this too. The reply is quick, and the wrong code of a very deep query is out of scope
- simplify skipped: 91 lines
- The running local backend container started before the change of `docker-compose.yml`, so it has no WebSocket limit until `docker compose up -d backend` creates it again

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
