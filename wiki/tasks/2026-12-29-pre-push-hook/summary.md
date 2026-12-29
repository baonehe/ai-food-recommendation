# Summary of pre-push-hook

> [!NOTE] Draft
> Created `2026-12-29` · Updated `2026-12-29` · Kind `feature` · Risk `low`

## What changed

`.githooks/pre-push` is a POSIX shell script that runs the `check:` line of `wiki/operations/commands.md` before a push that updates a branch, and a developer turns it on with one `git config` command. It stops the push when a check fails, the `check:` line is missing, Docker fails, `backend` or `frontend` is not running, or a running container was started from another folder. Read the ref reading and the folder test (`-ef`) in the hook closely.

## Why

A lint or type error can reach the remote and shows only when CI runs, unless the developer remembers to run the checks by hand.

## Acceptance criteria

- [x] AC1: a push with passing checks runs the `check:` line once and goes through · Evidence: `PrePushHookTest.test_a_push_goes_through_when_the_checks_pass`, `live/pre-push-hook-success-1.log`
- [x] AC2: a failed check stops the push · Evidence: `PrePushHookTest.test_a_failing_check_stops_the_push`
- [x] AC3: containers not running or Compose failing stops the push before any check · Evidence: `test_containers_that_do_not_run_stop_the_push_before_any_check`, `test_a_compose_error_is_shown`, `live/pre-push-hook-failure-1.log`
- [x] AC4: files on disk that differ from the push give one warning · Evidence: `test_files_that_differ_from_the_pushed_commit_give_one_warning`, `test_files_that_match_the_pushed_commit_give_no_warning`
- [x] AC5: a push that updates no branch runs no check · Evidence: `test_a_push_that_updates_no_branch_runs_no_check`
- [x] AC6: one `git config` command turns the hook on · Evidence: `test_the_command_of_the_setup_page_turns_the_hook_on`, `test_git_tracks_the_hook_as_executable`
- [x] AC7: a changed `check:` line runs at the next push, a missing one stops it · Evidence: `test_the_hook_runs_the_line_the_page_holds_now`, `test_a_page_without_a_check_line_stops_the_push`
- [x] AC8: the setup page explains the hook · Evidence: `DocsTest.test_the_setup_page_explains_the_pre_push_hook`
- [x] AC9: AC1 to AC5 and AC7 have tests that CI runs · Evidence: `python3 tests/test_ci_workflow.py`, run by the "Recorded commands" step of `ci.yml`

## Tests

- `python3 tests/test_ci_workflow.py`: 26 pass, 0 fail
- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), backend 304, frontend 80
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)

Not tested: a real `git push` that makes Git call the hook against the real containers, macOS, and Windows.

## Evidence

- Live check: `pre-push-hook` success pass, exit 0, `wiki/tasks/2026-12-29-pre-push-hook/live/pre-push-hook-success-1.log`. Failure pass, exit 1, `wiki/tasks/2026-12-29-pre-push-hook/live/pre-push-hook-failure-1.log`. Both ran the script directly with the line Git sends, against the real containers.

## Merge danger

- The "Recorded commands" step at `.github/workflows/ci.yml:18-19` runs the test file before the containers start. Read in the workflow: the stub `docker` keeps the new tests independent of them
- `DocsTest.test_pages_name_the_workflow` at `tests/test_ci_workflow.py:99-107` requires two strings in `wiki/CONVENTIONS.md`. Read in the test: the added sentence keeps both
- `core.hooksPath` replaces `.git/hooks` for every hook in a clone that sets it. The setup page says so, as AC8 asks

## Handover checklist

Not required for this task.

## How to check

- Low risk: read **What changed** and **Evidence**.

## Decisions made without asking

- Review round 1: the hook now also stops a push when a running container's `com.docker.compose.project.working_dir` label is not this checkout. `plan.md` does not list this outcome. The setup page sentence on worktrees changed to match. Undo by removing the `docker inspect` loop in `.githooks/pre-push` and its test.
- By the user's answer: the hook is not staged during the build, since the commit records mode 100755 from the file. `test_git_tracks_the_hook_as_executable` checks that the file on disk is executable, and checks the tracked mode 100755 once Git tracks it. This differs from the AC6 line under Proof in `plan.md`. Undo by restoring the assertion on `git ls-files -s` alone.

## Wiki updates

none

## Rollback

Two-way. A revert removes the hook and its section in the setup page. A clone that still has `core.hooksPath` set then finds no hook and pushes as before, and `git config --unset core.hooksPath` clears the setting.

## Deployment

None.

## After merge

None.

## Open items

- Test Result: a real `git push` with the hook on was not run against the real containers, because a guard refused to set `core.hooksPath`
- Test Result: no test fails if the folder test goes back to comparing `pwd -P` strings. The user accepted this gap
- Test Result: the hook was not tried on macOS or Windows
- Danger: without a `.gitattributes`, a Windows clone with `core.autocrlf=true` may check out the hook with CRLF, so every push with the hook on may fail
- Danger: after the folder is renamed or moved while the containers run, the message names only `git push --no-verify`, not recreating the containers
- Danger: a failing `docker inspect` is reported as `Docker Compose failed`
- Test Result: no test makes `docker compose ps -q` or `docker inspect` fail

## Cost

Sessions 2 · Turns 8 · Active time 37m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 42 | 89,254 | 2,325,511 | 30,593 |
| `claude-sonnet-5-6` | 160 | 165,726 | 9,132,392 | 53,177 |
| `claude-opus-5-6`, subagents | 24 | 124,324 | 348,118 | 22,172 |
| `claude-sonnet-5-6`, subagents | 172 | 426,190 | 3,177,570 | 71,509 |
| Total | 398 | 805,494 | 14,983,591 | 177,451 |

## Related

None
