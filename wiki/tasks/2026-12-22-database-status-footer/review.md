# Review of database-status-footer

> [!SUCCESS] Cleared
> Created `2026-12-22` · Updated `2026-12-22` · Skills `code-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `2` · Commit `561bdfbeab14bc285635148e4a150958f94865e1` · Tree `93441a7ffb0950a157ac74db39dfb5d6ba365429`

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

- [x] (code-review) apps/frontend/src/app/database-status-footer.test.tsx:244: `resolve(answer(true))` hands `fetch` the function `answer` returns instead of a response, so the held-check and clock-set-back tests at lines 254 and 264 run the `NETWORK_ERROR` path, not the successful check they set up, and no assertion notices; fix: `resolve(answer(true)())` · also raised by spec · fixed in round 1 · raised in round 1

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (standards) apps/frontend/src/app/database-status-footer.test.tsx:29-35: Duplicated Code, `neverAnswer` repeats the never-answering `fetch` stub of `apps/frontend/src/app/page.test.tsx:113-119`; fix: move it to one shared test helper · raised in round 1
- [ ] (standards) docs/architecture/frontend.md:30: the diff adds the `database-status` widget here, but the `widgets` row of `wiki/ARCHITECTURE.md:52` still lists only `app-header`; fix: add it to that row · raised in round 1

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

- the footer on the 404 page and in a real browser, since no test renders the 404 page and `test-report.md` records no live drive or browser check yet

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: `docs/deploy.md` under `How a change reaches production` says a merge into `main` deploys the backend on Render after its checks and the frontend on Vercel, and `databaseReachable` is in `apps/backend/app/graphql/schema.py` on `dev` but not on `main`
- Before rollout: release the backend with `databaseReachable` first, or confirm Render serves it right after the merge, because until then every visitor reads "Không liên lạc được máy chủ"
- Before rollout: record who watches a release and what triggers a rollback in `wiki/SCOPE.md`, which has no `How a release reaches production, who watches it, and what triggers a rollback` section, with `/baozi-wiki scope`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
