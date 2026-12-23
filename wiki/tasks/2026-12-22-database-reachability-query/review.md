# Review of database-reachability-query

> [!SUCCESS] Cleared
> Created `2026-12-22` · Updated `2026-12-22` · Skills `code-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `3` · Commit `e9105bbcfa5fa91ee1511763a36908c25fd60b53` · Tree `51fbcbe341f596b59adbf591f2dccc96a245b0f8`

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
- [x] (code-review) apps/backend/app/repositories/database.py:9: the 8-second deadline stops the wait but not the thread, and no timeout in db.py ends a read on a connection that stays open and gets no reply, so after a pooler or proxy stops answering on 4 pooled connections `databaseReachable` stays `false` with `TimeoutError` while the database answers on a new connection, until a restart, against requirement.md:41 (reproduced through a local TCP proxy that stops forwarding: still `false` 30 s later); fix: give the check a limit that ends its own I/O, such as a psycopg async connection cancelled by `wait_for`, with a test through a proxy that stops forwarding · also raised by spec · raised in round 1 · fixed in round 2

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->
- [x] (code-review) apps/backend/app/services/database_status.py:18: when `database.disconnect` raises `OSError` (`os.dup` with no file descriptor left, or `shutdown` on a socket the peer just reset), `stop` neither cancels nor awaits the check and lines 34-35 are skipped, so the slot is freed while the task may still hold its connection, the warning names `OSError` instead of `TimeoutError`, and the task's exception is never retrieved; fix: catch `OSError` around `disconnect`, then cancel and await the check before the slot is released · fixed in round 2 · raised in round 2

## 🟢 Suggestion
<!-- Optional. -->
- [x] (standards) apps/backend/tests/test_database_reachable.py:64: Mysterious Name, `running` is never decremented, so it counts pings that started and not pings in flight; fix: rename it `started` · raised in round 1 · fixed in round 2
- [x] (standards) apps/backend/app/services/database_status.py:1: this module and `repositories/database.py` have no row in the current-to-target table of docs/architecture/backend.md section 9, which wiki/ARCHITECTURE.md:61 says maps each current file to its new place; fix: add the two rows · raised in round 1 · fixed in round 2
- [ ] (code-review) apps/backend/app/repositories/database.py:13: the check's connection takes only the URL settings, not the `statement_timeout` in `connect_args` of `app/db.py`, so a `select 1` left on a stalled server after the socket is shut has no limit set by the app; fix: pass the same `options` in `connection_settings` · raised in round 2
- [ ] (code-review) apps/backend/app/services/database_status.py:11: a semaphore that has had a waiter stores its event loop, so the `WeakKeyDictionary` value keeps its own key alive and no entry is freed (seen: 3 closed loops, 3 entries after `gc.collect()`); fix: use a plain `dict` · raised in round 2
- [ ] (standards) apps/backend/tests/test_database_reachable.py:229: Mysterious Name, `..._hold_at_most_four_threads` counts coroutines since the thread pool was removed; fix: rename it `..._run_at_most_four_checks` · also raised by code-review · raised in round 2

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
- the stall and the socket shutdown behind Supabase's session pooler, on Render, and over TLS: the tests use a local TCP proxy with `sslmode=disable` against the compose Postgres
- `shutdown` raising `OSError` in `disconnect`: judged by reading, the new test makes only `os.dup` raise

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->
- Evidence: the diff changes no migration, flag, or deploy file, `render.yaml` keeps its health check on `{ health }`, docs/deploy.md `How a change reaches production` deploys the backend after the merge to `main`, and in this round the 18 tests of test_database_reachable.py, `ruff check`, `ruff format --check`, and `mypy app` passed; test-report.md records 169 passed for the full suite, a count that does not include the two cases of the new test
- Before rollout: after the deploy, send `{ databaseReachable }` to the Render URL and confirm `true`, since the tests do not cover the Supabase session pooler or `sslmode=require`
- Before rollout: check that the session pooler's connection limit leaves room for up to 4 check connections beside the app's pool, since each check of this public field now opens its own connection
- Before rollout: record who watches a release and what triggers a rollback, since wiki/SCOPE.md has no `How a release reaches production, who watches it, and what triggers a rollback` section

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
