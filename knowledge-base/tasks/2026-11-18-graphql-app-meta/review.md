# Review of graphql-app-meta

> [!SUCCESS] Cleared
> Created `2026-11-18` · Updated `2026-11-18` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `77d82e6e2efdc9a1420b24a3d541f9a65b7659bd` · Tree `78c8d3699243da96a6ca028daefe745b6fae469d`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway with
     `task-step.sh --set . <task> review <status>`. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, baozi-reviewer when
     /baozi-review dispatched it. Only a task:n-a review says none.
     Round counts the /baozi-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran. Tree is the working tree as it stood then, from
     review-delta.sh --snapshot, and the next round diffs from it, so
     uncommitted fixes do not stay in every later delta. A review.md with
     no Tree diffs from Commit. -->

## 🔴 Blocking
<!-- Must be fixed before /baozi-handover. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security-review) file:line: finding`. Tick to
     `- [x] (security-review) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     source that raised the finding, one of code-review, security-review,
     spec, and standards, and /baozi-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (code-review) apps/backend/app/graphql/schema.py:86: `app_meta` is a sync resolver that makes a blocking database read, and `GraphQLRouter` in `apps/backend/app/main.py:20` runs it on the event loop. While `app_meta` is locked or the database is slow, each `appMeta` call stalls every other request for up to the `lock_timeout` of 2 s, `statement_timeout` of 5 s, or `connect_timeout` of 3 s set in `apps/backend/app/db.py:16-18`. `app_info` at `schema.py:57` has the same shape, and `requirement.md:56` keeps it unchanged, so a fix for both resolvers belongs in its own task. On the same line, code-review also reports that a non-string key, such as `{ appMeta(key: Schema_version) }`, fails graphql-core validation, and `CodedErrors.anonymise_error` at `schema.py:36` keeps that message, so the `BAD_REQUEST` reads "String cannot represent a non string value: Schema_version" and repeats the key. `requirement.md:45` covers only string keys, so whether this case counts is a gap for `/baozi-task`.
- [ ] (code-review) apps/backend/tests/test_app_meta.py:92: the test asserts only the `BAD_REQUEST` code, and an unknown field answers the same code, so `progress.md` records it passing before `appMeta` existed. Asserting `data` and the message, as the test at `test_app_meta.py:80` does, would tie it to the resolver.
- [ ] (code-review) knowledge-base/tasks/2026-11-18-graphql-app-meta/progress.md:3: every breakdown item is ticked, but the status callout and `implement.status` in `steps.yml` still say In progress. The template comment at `progress.md:6` says the status is Complete once every item is ticked.

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/backend/app/graphql/schema.py:92: the `OperationalError` to `DATABASE_UNAVAILABLE` mapping copies `schema.py:58-63`, which standards also reports as Duplicated Code. One rule in `CodedErrors.anonymise_error` would replace both copies once a third database field arrives. `plan.md:71` chose the copy for now.
- [ ] (code-review) apps/backend/app/graphql/schema.py:9: the imported module `app_meta` shares its name with the method `Query.app_meta`, and the method body depends on Python resolving the name to the module global. Importing it as `app_meta_repository` would remove the dependency. `plan.md:69` chose the shared name to mirror `app_info`.
- [ ] (code-review) apps/backend/tests/test_app_meta.py:24: the `client` and `unreachable_database` fixtures and `UNREACHABLE_URL` are copied again. `plan.md:73` chose per-file copies, and `progress.md:49` lists a shared `tests/conftest.py` as a separate task.
- [ ] (code-review) apps/backend/tests/test_app_meta.py:120: `admin.dispose()` sits outside a `finally`, and the admin engine has no `lock_timeout`, as in `test_app_info.py:122-133`. A failing `client.post` would leak the admin connection for the rest of the session.
- [ ] (code-review) knowledge-base/tasks/2026-11-18-graphql-app-meta/progress.md:46: the note says this change is not committed, but checkpoint commit `60cab3d` holds `schema.py` and `test_app_meta.py`.
- [ ] (standards) apps/backend/tests/test_app_meta.py:60: Duplicated Code. The literal `'{ appMeta(key: "schema_version") }'` repeats at lines 60, 104, and 119. A module constant, like `APP_INFO_QUERY` in `test_app_info.py`, would keep the inline-literal form the plan chose.
- [ ] (standards) apps/backend/tests/test_app_meta.py:84: Duplicated Code. `[error["extensions"]["code"] for error in body["errors"]]` repeats at lines 84, 97, 107, and 123. `test_app_info.py` writes it inline the same way.

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-knowledge command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run. -->

- The event-loop stall and the non-string key echo at `schema.py:86` come from reading the code. Neither was reproduced against a running server.
