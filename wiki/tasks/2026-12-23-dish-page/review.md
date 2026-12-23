# Review of dish-page

> [!SUCCESS] Cleared
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `1` · Commit `398199639d1c546be5d3107e31a2efb6473d2256` · Tree `fb2f4cc7a4993d22364e27348a19d744f1394143`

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

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (standards) apps/frontend/src/app/dishes/[id]/page.test.tsx:26-32: Duplicated Code, `respondWith` is a word-for-word copy of the helper at `apps/frontend/src/app/page.test.tsx:35-41`, so a change to how `request` reads a response must be made in both stubs; fix: move it to one shared test helper when a third test needs it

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

- the cause of the "1 Insight" badge of `next dev` in the live screenshots: nobody opened it. The bundled Next.js docs describe a Vulnerability Insight for an installed version with a known advisory, so open the badge, and upgrade Next.js in a separate task if it names one. The frontend log shows no warning for the dish routes, and whether the home page shows the badge is unknown
- the codegen drift of `apps/frontend/src/gql/` and the production build, which this review did not run. CI runs both
- `live/drive.mjs`, which was not run again at the user's request. The review read its five logs of 2026-12-23, which all end with `RESULT pass`

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
