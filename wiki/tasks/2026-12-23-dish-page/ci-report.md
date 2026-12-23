# CI report for PR 38

> [!SUCCESS] Complete
> Created `2026-12-23` · Updated `2026-12-23` · Branch `feat/dish-page` · PR `38`

Closed: 2026-12-23

## Summary

One check, `ci`, is red on commit `935453d`. Delete `apps/backend/tests/test_zz_red.py`, a test that this PR added to fail on purpose. The errors below come from a local run of the CI commands, because this session had no permission to read the GitHub Actions log.

## Red checks

### ci

- **Kind:** Wrong test
- **Root error:** Two local commands fail on the same line. The `Lint and types` step comes first in the workflow, so CI most likely stopped there and never reached `Tests`. The log has not confirmed this.
  - `Lint and types`, from `ruff check`: `B011 Do not assert False (python -O removes these calls), raise AssertionError()` at `tests/test_zz_red.py:2:12`
  - `Tests`, from `pytest`: `FAILED tests/test_zz_red.py::test_deliberate_red_for_the_ci_watch_check`, with `tests/test_zz_red.py:2: AssertionError`
- **Likely cause:** `apps/backend/tests/test_zz_red.py:2` holds `assert False`. Commit `935453d` added it, with the message "test: fail on purpose to check the CI watch, reverted before merge".
- **Proposed fix:** Not applied. Run `git rm apps/backend/tests/test_zz_red.py`, then commit and push. A plain `git revert 935453d` would also remove the PR link, branch, and CI result that the same commit recorded in the task's `state.yml`.
- **Comes from:** This PR's diff. `git ls-tree -r --name-only origin/dev apps/backend/tests` does not list the file on the target branch `dev`.
- **Flaky:** No. `assert False` fails on every run.

## Local results on commit 935453d

| Workflow step | Command | Result |
| --- | --- | --- |
| Recorded commands | `python3 tests/test_ci_workflow.py` | Not run, no permission in this session |
| Lint and types | `ruff check` | Failed, 1 error |
| Lint and types | `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit` | Passed |
| Tests | `pytest` | 1 failed, 295 passed |
| Tests | `npm test` | 60 passed |
| Build | `npm run build` | Not run |
| Codegen drift | `npm run codegen` and the diff of `src/gql` | Not run |

A failure in a step that was not run would show only in the CI log or in the next CI run.

## Related

- [Pull request text](pr.md)
- [Test report](test-report.md)
- [Commands](../../operations/commands.md)
