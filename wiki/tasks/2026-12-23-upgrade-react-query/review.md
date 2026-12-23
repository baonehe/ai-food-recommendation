# Review of upgrade-react-query

> [!SUCCESS] Cleared
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review` · Reviewer `baozi-code-reviewer` · Round `1` · Commit `46fd598f601f85f4adf2359ba2c2af0f6801d859` · Tree `30c85da3e634a59e9ff030092bb6322c252c36ea`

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

- The source difference between 5.105.3 and 5.108.9. The reviewers relied on the comparison and the pasted changelog in `progress.md`, where the text of 5.108.7 (#12787) and 5.108.1 (#12636) is cut off at its end
- The production build, which the reviewers did not run again because it writes to `.next/`. `test-report.md` records exit 0
- The backend tests, which the reviewers did not run because the change touches no backend file. `test-report.md` records 295 passed
- The `ci` workflow, which has not run because no pull request exists yet

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: the diff changes only the range and the two `@tanstack` entries. Both `resolved` addresses stay on `registry.npmjs.org`, and neither entry has `hasInstallScript`
- Evidence: `live/drive.log` ends with `RESULT pass` on 5.108.9. The footer followed Postgres down in 59.8 s and up in 59.6 s, and showed the backend as unreachable in 59.9 s, against a limit of 70 s
- Evidence: a revert of the commit undoes the change, as **Rollback** in `plan.md` says, and no stored data or public contract changes
- Evidence: `npm audit signatures`, which `plan.md:45` requires, passes in the `frontend` container with both `@tanstack` packages at 5.108.9. It verified the registry signatures of all 642 audited packages and 217 attestations, and reported none invalid or missing. **Noticed** in `progress.md` records the run, and the reviewer's own run on 2026-12-23 gave the same counts
- Before rollout: confirm that `ci` passes on the pull request, because AC3 needs it and it has not run
- Before rollout: name who watches the release and what triggers a rollback, because `wiki/SCOPE.md` has no section on how a release reaches production. `docs/deploy.md:26` gives only the path from `dev` through `main` to Vercel
- Before rollout: after the Vercel deploy, check the home page and the footer on the production address, because the backend's CORS setting refuses preview addresses

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Test report](test-report.md)
