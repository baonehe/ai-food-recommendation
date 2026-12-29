# Progress on pre-push-hook

> [!SUCCESS] Complete
> Created `2026-12-29` · Updated `2026-12-29` · Started at `72d744c85035d23d78e1c3815eebdf31f65066a6`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Run the `check:` line of the page on a push, let the push through when it passes, and stop it when it fails or when the line is missing or empty. The checks get no stdin, since Git sends the list of refs there (AC1, AC2, AC7, AC9)
- [x] 2. Stop the push before any check when Compose fails or does not list `backend` and `frontend` as running, with a message for each case. The hook reads only the stdout of `docker compose ps --status running --services`, compares whole lines, and leaves stderr on the terminal, so Compose's own error and warnings show (AC3, AC9)
- [x] 3. Let a push that updates no branch through with no check and no call to Docker: a push that only deletes, only pushes tags, or has nothing new. A push that updates a branch and also pushes a tag or deletes a ref still runs the checks (AC5, AC9)
- [x] 4. Print one warning before the checks when `apps/backend` or `apps/frontend` holds uncommitted or untracked files, or when a commit pushed to a branch is not the checked-out one. Tags do not count. The hook passes `--untracked-files=normal` to `git status`, so a developer's own setting cannot hide a file (AC4, AC9)
- [x] 5. Track the hook with mode 100755, and write the section on turning it on in the setup page, with a test that runs the command from the page in a temporary repository. The section also says that a push from a linked worktree stops as if the containers were down, and to read `.githooks/pre-push` and the `check:` line before pushing from someone else's branch, or to push it with `--no-verify`. Name the hook in `wiki/CONVENTIONS.md` beside CI as something that runs the `check:` line (AC6, AC8)

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- Review round 1: the hook now also stops a push when a running container's `com.docker.compose.project.working_dir` label is not this checkout. `plan.md` does not list this outcome. The setup page sentence on worktrees changed to match. Undo by removing the `docker inspect` loop in `.githooks/pre-push` and its test.

- By the user's answer: the hook is not staged during the build, since the commit records mode 100755 from the file. `test_git_tracks_the_hook_as_executable` checks that the file on disk is executable, and checks the tracked mode 100755 once Git tracks it. This differs from the AC6 line under Proof in `plan.md`. Undo by restoring the assertion on `git ls-files -s` alone.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify skipped: 47 lines

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

- None.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
