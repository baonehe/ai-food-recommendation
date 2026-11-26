# Review of server-quarter

> [!SUCCESS] Cleared
> Created `2026-11-26` · Updated `2026-11-26` · Skills `code-review · spec` · Reviewer `baozi-reviewer` · Round `1` · Commit `2cfd21b8ebb510fd3bdb32578b45f3d8b9bf98c9` · Tree `29830c42248383579f625db2de79b55f98ab8747`

## 🔴 Blocking

## 🟡 Should fix

- [ ] (code-review) apps/backend/tests/test_server_quarter.py:15: `utc_quarter()` copies the resolver's formula `(month - 1) // 3 + 1`, so a wrong formula changed in both places still passes the expected-value test; check fixed dates such as 2026-03-31 (quarter 1) and 2026-04-01 (quarter 2), or use a month-to-quarter table

## 🟢 Suggestion

- [ ] (code-review) apps/backend/tests/test_server_quarter.py:51: the test indexes `data.serverQuarter` without first asserting status 200 and no `errors`, so a resolver error shows as a `TypeError` instead of the GraphQL error message

## Standards not recorded

- CONVENTIONS.md → /baozi-wiki conventions
- ARCHITECTURE.md → /baozi-wiki architecture

## Not checked

- the lint and format commands in `wiki/operations/commands.md`, which does not exist, so no finding was matched against a named check

## Rollout review

## Related

None
