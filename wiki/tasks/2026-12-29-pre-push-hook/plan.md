# Plan for pre-push-hook

> [!SUCCESS] Approved
> Created `2026-12-29` · Updated `2026-12-29` · Kind `feature` · Risk `low` · Requirement `327899773 5485`

## Agreed scope

Files to create or modify:

- `.githooks/pre-push`: the new hook, a shell script that reads the `check:` line from `commands.md` at each push
- `tests/test_ci_workflow.py`: tests of the hook and of the setup page. CI already runs this file, so `ci.yml` does not change
- `wiki/operations/setup.md`: how to turn the hook on, skip it once, and turn it off
- `wiki/CONVENTIONS.md`: one more sentence, because the page records what runs the `check:` line

Behavior in scope:

- Stop the push when a check fails, the containers do not run, Compose fails, or the `check:` line is missing
- Warn when the files on disk differ from the commit being pushed
- Skip the checks when the push updates no branch

Out of scope: tests, build, codegen drift, a pre-commit hook, auto-fix, starting the containers, checking the commit in a separate checkout, and a linked worktree.

## Options considered

The hook reaches exactly one outcome per push, decided in this order:

| Order | Outcome | Decided by | Exit code |
| --- | --- | --- | --- |
| 1 | `nothing to check` | No line on stdin has a remote ref under `refs/heads/` and a local object id other than all zeros | 0 |
| 2 | `no check line` | The page has no `check:` line, or an empty one | 1 |
| 3 | `Compose failed` | `docker compose ps` exits with an error | 1 |
| 4 | `containers down` | `backend` or `frontend` is not in its list | 1 |
| 5 | `checks failed` | The `check:` line exits with an error | 1 |
| 6 | `checks passed` | The `check:` line exits with 0 | 0 |

The warning about files on disk is printed before outcomes 5 and 6 and changes neither.

### Option A: A shell hook that reads the `check:` line at each push

`.githooks/pre-push` is a POSIX shell script. It takes the first `check:` line of `wiki/operations/commands.md` with `sed` and runs it with `sh -c`. The cost is a second small parser of that line, beside `command_line` in `tests/test_ci_workflow.py`.

### Option B: A shell hook that holds a copy of the line

The hook holds the six commands, and a test compares them with the page, as the test for `ci.yml` does today. The hook needs no parser and still works when the page is moved. The cost is one more file to edit each time the line changes.

### Recommendation

Option A, because AC7 asks that a changed line runs at the next push with no edit to the hook, and Option B needs that edit.

## Breakdown

1. Run the `check:` line of the page on a push, let the push through when it passes, and stop it when it fails or when the line is missing or empty. The checks get no stdin, since Git sends the list of refs there (AC1, AC2, AC7, AC9)
2. Stop the push before any check when Compose fails or does not list `backend` and `frontend` as running, with a message for each case. The hook reads only the stdout of `docker compose ps --status running --services`, compares whole lines, and leaves stderr on the terminal, so Compose's own error and warnings show (AC3, AC9)
3. Let a push that updates no branch through with no check and no call to Docker: a push that only deletes, only pushes tags, or has nothing new. A push that updates a branch and also pushes a tag or deletes a ref still runs the checks (AC5, AC9)
4. Print one warning before the checks when `apps/backend` or `apps/frontend` holds uncommitted or untracked files, or when a commit pushed to a branch is not the checked-out one. Tags do not count. The hook passes `--untracked-files=normal` to `git status`, so a developer's own setting cannot hide a file (AC4, AC9)
5. Track the hook with mode 100755, and write the section on turning it on in the setup page, with a test that runs the command from the page in a temporary repository. The section also says that a push from a linked worktree stops as if the containers were down, and to read `.githooks/pre-push` and the `check:` line before pushing from someone else's branch, or to push it with `--no-verify`. Name the hook in `wiki/CONVENTIONS.md` beside CI as something that runs the `check:` line (AC6, AC8)

## Proof

- AC1 → `tests/test_ci_workflow.py::PrePushHookTest.test_a_push_goes_through_when_the_checks_pass`
- AC2 → `tests/test_ci_workflow.py::PrePushHookTest.test_a_failing_check_stops_the_push`
- AC3 → `tests/test_ci_workflow.py::PrePushHookTest.test_containers_that_do_not_run_stop_the_push_before_any_check` and `tests/test_ci_workflow.py::PrePushHookTest.test_a_compose_error_is_shown`. `tests/test_ci_workflow.py::PrePushHookTest.test_compose_warnings_do_not_stop_the_checks` covers a missing `.env`: warnings on stderr, both services on stdout, exit code 0
- AC4 → `tests/test_ci_workflow.py::PrePushHookTest.test_files_that_differ_from_the_pushed_commit_give_one_warning` and `tests/test_ci_workflow.py::PrePushHookTest.test_files_that_match_the_pushed_commit_give_no_warning`, with the cases under Test seams
- AC5 → `tests/test_ci_workflow.py::PrePushHookTest.test_a_push_that_updates_no_branch_runs_no_check`, with the stub reporting the containers as down, for a deleted branch, a deleted tag, a pushed tag, and nothing new, and `tests/test_ci_workflow.py::PrePushHookTest.test_a_branch_pushed_with_a_tag_or_a_deletion_runs_the_checks`
- AC6 → `tests/test_ci_workflow.py::PrePushHookTest.test_the_command_of_the_setup_page_turns_the_hook_on` and `tests/test_ci_workflow.py::PrePushHookTest.test_git_tracks_the_hook_as_executable`, which reads the mode from `git ls-files -s`. No test runs `chmod` on the hook
- AC7 → `tests/test_ci_workflow.py::PrePushHookTest.test_the_hook_runs_the_line_the_page_holds_now` and `tests/test_ci_workflow.py::PrePushHookTest.test_a_page_without_a_check_line_stops_the_push`
- AC8 → `tests/test_ci_workflow.py::DocsTest.test_the_setup_page_explains_the_pre_push_hook`
- AC9 → `tests/test_ci_workflow.py::PrePushHookTest`, which the "Recorded commands" step of `.github/workflows/ci.yml` runs

## Constraints met

- C1 → a POSIX shell script that calls only Git, Docker Compose, and standard utilities such as `sed` (item 1)
- C2 → the hook reads the line from the page, and neither the page nor `ci.yml` changes (item 1)
- C3 → the hook writes no file and runs only the `check:` line, which holds no auto-fix command (item 1)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `.githooks/pre-push`: the new hook, tracked as executable
- `tests/test_ci_workflow.py`: the tests of the hook and of the setup page
- `wiki/operations/setup.md`: how to turn the hook on, skip it, and turn it off
- `wiki/CONVENTIONS.md`: names the hook beside CI as something that runs the `check:` line
<!-- scope:end -->

## Patterns to mirror

- `tests/test_ci_workflow.py:9-15`: how the first `check:` line is found, which the hook must match
- `tests/test_ci_workflow.py:110-114`: the helper that takes one section of a page, for the test of the setup page
- `tests/test_ci_workflow.py:190-204`: a test that calls Git through `subprocess`
- `apps/backend/tests/test_dish_spice_level_migration.py:189-197`: a stub program written as a shell script with mode 755. The new tests put a stub `docker` first on `PATH`

## Blast radius

- The "Recorded commands" step at `.github/workflows/ci.yml:18-19` runs the test file before the containers start. Read in the workflow: the stub `docker` keeps the new tests independent of them
- `DocsTest.test_pages_name_the_workflow` at `tests/test_ci_workflow.py:99-107` requires two strings in `wiki/CONVENTIONS.md`. Read in the test: the added sentence keeps both
- `core.hooksPath` replaces `.git/hooks` for every hook in a clone that sets it. The setup page says so, as AC8 asks

## Answered up front

- Tests: `python3 tests/test_ci_workflow.py && docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Questions the build may raise: None: the requirement settles each outcome of the hook
- Critique: a tag pushed onto a commit the remote already has would run the checks → changed: only a push that updates a branch runs them, by the user's answer to Q6

## Test seams

- A real `git push` from a temporary repository to a temporary bare one, with a stub `docker` on `PATH`. It catches a wrong exit code, message, order, or reading of the refs. It misses a change in what the real Compose prints
- One push with the real containers to a temporary bare repository, by hand in the live step. It catches a `check:` line that behaves differently inside a hook. It does not run in CI

The temporary repositories set their own `user.name` and `user.email`, and run with `GIT_CONFIG_GLOBAL=/dev/null` and `GIT_CONFIG_NOSYSTEM=1`, because the CI runner has no Git identity and a developer's own settings could change the result. The stub `docker` reads its stdin on `exec`, and a test asserts that it is empty.

| Case for AC4 | Warning |
| --- | --- |
| A changed file in `apps/backend` | One, and the push goes through |
| An untracked file in `apps/frontend`, also with `status.showUntrackedFiles` set to `no` | One, and the push goes through |
| A pushed branch that is not the checked-out commit | One, and the push goes through |
| All three at once | One, and the push goes through |
| Nothing changed | None |
| An ignored file, or a changed file outside the two folders | None |
| The checked-out branch, pushed with a tag of an older commit | None |

## Replaced tests

## Risks

- Riskiest: item 1, because the `docker compose exec` commands run inside a Git hook for the first time, where stdin holds the refs and Git sets its own environment variables
- An uncommitted fix can let a push pass that CI then fails. The warning of item 4 covers it (K1)
- A push during the installation of dependencies can fail inside a tool although the containers run (K2)
- The hook is a tracked file, so a push from a checked-out branch runs the hook and the `check:` line of that branch. Someone who checks out a stranger's branch and pushes runs that branch's code on their machine. The setup page warns of it
- `core.hooksPath` applies to every linked worktree of the clone. Compose names its project after the folder, so in a worktree the hook reports the containers as down while the main stack runs, and `docker compose up` there starts a second stack. The setup page says to push from a worktree with `--no-verify`
- With `.env` missing, Compose prints warnings on stderr at each push and still lists the containers, as a run with an empty env file showed on 2026-12-29
- Risk is `low`, because the hook is off until a developer turns it on, no product code depends on it, and a revert undoes it
- A branch from before this change has no `.githooks/` folder, so a push from it runs no check and prints nothing
- `uv run` in the `check:` line may update `uv.lock` when it no longer matches `pyproject.toml`, as it does when the line is run by hand
- Docker that hangs also hangs the push, because the hook has no timeout. Ctrl+C ends it

## Rollback

Two-way. A revert removes the hook and its section in the setup page. A clone that still has `core.hooksPath` set then finds no hook and pushes as before, and `git config --unset core.hooksPath` clears the setting.

## Related

- [The requirement](requirement.md)
- [Commands](../../operations/commands.md)
- [Setup](../../operations/setup.md)
