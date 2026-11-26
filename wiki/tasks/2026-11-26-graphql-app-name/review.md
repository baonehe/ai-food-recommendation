# Review of graphql-app-name

> [!SUCCESS] Cleared
> Created `2026-11-26` · Updated `2026-11-26` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `29e25339ffdcfacc8c3cab4945dd12625a2ff8c3` · Tree `1d15a4eff0e5c2ecf9d9199cc3483261c5260f85`

## 🔴 Blocking

## 🟡 Should fix

- [ ] (code-review) apps/frontend/src/app/page.tsx:33: the page now requires `appName`, so a frontend from this branch served against a backend without `AppInfo.appName` gets `BAD_REQUEST` and shows only the fallback alert in place of the `Schema version: 1` line that works today. plan.md Risks accepts this because both apps deploy from this repository, so the remedy is the deploy order under Rollout review

## 🟢 Suggestion

- [ ] (code-review) apps/frontend/src/app/page.tsx:31: `toState` checks `appName` only with `== null`, as it already did for `dbSchemaVersion`, so a malformed response with a non-string `appName` such as an object reaches React as a child and throws instead of showing the generic alert. A `typeof ... === "string"` check on both fields would cover it
- [ ] (standards) apps/backend/tests/test_app_info.py:89-99: Duplicated Code, the new database-down test repeats the body of `test_app_info_reports_database_unavailable_without_exception_text` at lines 76-86 and differs only in the query. One test parametrized over `APP_INFO_QUERY` and `APP_NAME_QUERY` would hold both

## Standards not recorded

## Not checked

- the test suites, the `check:` line, and the live drive of `schema-version-page`, which this review did not run. It relies on `test-report.md` for test results

## Rollout review

- Evidence: plan.md Rollback reverts one commit and touches no data, and wiki/ARCHITECTURE.md records that no deployment exists yet.
- Before rollout: deploy the backend before the frontend, because the new page treats a missing `appName` as an error and an older backend rejects the query with `BAD_REQUEST`.

## Related

None
