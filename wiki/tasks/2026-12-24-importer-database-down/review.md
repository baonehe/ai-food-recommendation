# Review of importer-database-down

> [!SUCCESS] Cleared
> Created `2026-12-24` · Updated `2026-12-24` · Skills `code-review · security-review` · Reviewer `baozi-code-reviewer` · Round `2` · Commit `a4d6a717d26bf12607fd24ab531b51297a935e24` · Tree `58be459f3eb0466ea6db704cb1e95749ea7bb996`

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

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (code-review) apps/backend/app/importer.py:58: only `OperationalError` is caught, but psycopg raises SQLSTATE XX000 as `InternalError`, and the Supabase session pooler that `docs/deploy.md:32` names is expected to report a lost backend with that state (not reproduced), so a production import that loses its database midway through the pooler still ends in a traceback and exit 1 instead of the line and exit 3 of AC4; fix: catch `DBAPIError`, treat `connection_invalidated` as unavailable for any of its classes, and keep the missing-SQLSTATE test for `OperationalError` alone · fixed in round 1 · raised in round 1

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/backend/app/db.py:27: a missing SQLSTATE also covers a query the client library refuses to send, so a file with more than 65,535 dishes, whose ids `write_catalog` binds one by one at `apps/backend/app/repositories/catalog.py:167`, would end with `database unavailable` and exit 3 while the database is up (not reproduced, and the source list holds 445 rows); fix: accept a missing SQLSTATE only when `error.statement is None`, which is a failed connection · raised in round 1

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-wiki command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

- api/common/authorization.md → /baozi-wiki api common
- api/common/authentication.md → /baozi-wiki api common

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- the tests, lint, and type check, which this review did not run because the full suite was running in the same containers
- the error the Supabase session pooler really sends when it loses its database, and the same loss over TLS. The new test sends an XX000 error from a stand-in pooler without TLS
- an import of more than 65,535 dishes, which no recorded command covers
- a connection lost during the commit itself, which no test drives (K2)
- a network that drops without closing the connection, which no recorded command covers
- a secret added and later removed in the branch's commits, because the search of the whole branch diff was refused by the permission prompt

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
