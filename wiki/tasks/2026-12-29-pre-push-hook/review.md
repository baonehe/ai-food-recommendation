# Review of pre-push-hook

> [!SUCCESS] Cleared
> Created `2026-12-29` · Updated `2026-12-29` · Skills `code-review · standards` · Reviewer `baozi-code-reviewer` · Round `4` · Commit `72d744c85035d23d78e1c3815eebdf31f65066a6` · Tree `c7a13cc085e9b5baa5863a390b3105516afe5ebc`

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

- [x] (code-review) .githooks/pre-push:5: `read` splits Git's local ref column on spaces, and Git passes a revision expression there as typed, so `git push origin 'HEAD@{1 hour ago}:main'` shifts the columns, `remote_ref` no longer matches `refs/heads/*`, and the branch is pushed with no check and no message; fix: take the remote ref and the local object id counting from the end of the line, with globbing off if `set --` is used, and add a test for a refspec with spaces · fixed in round 1 · raised in round 1
- [x] (code-review) .githooks/pre-push:22: `docker compose ps` finds containers by project name, which comes from the folder name because `docker-compose.yml` sets no `name:`, so a push from a second clone or worktree with the same folder name, while the first stack runs, checks the other checkout's files and can push lint errors, against what `wiki/operations/setup.md:47` says of a worktree; fix: stop unless the running containers' `com.docker.compose.project.working_dir` label is this checkout, and test it · fixed in round 1 · raised in round 1
- [x] (standards) tests/test_ci_workflow.py:462: the new test of the letter-case fix calls `skipTest` on a filesystem that tells letter cases apart, so on the `ubuntu-latest` runner of CI the test never runs, and putting back the `pwd -P` string comparison at `.githooks/pre-push:50` leaves CI green; fix: get a `Floor exceptions` line for this skip through `/baozi-plan`, since only a case-insensitive filesystem reproduces the case, and run the test once on macOS · also raised by code-review · fixed in round 3 · raised in round 3

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (code-review) .githooks/pre-push:51: the checkout test compares two `pwd -P` strings, which may keep different letter case on a case-insensitive filesystem such as the macOS default (not tried on macOS), so a push from the right checkout may be stopped as `another checkout` and no check runs; fix: compare the folders themselves with `[ ! "$folder" -ef . ]` in place of the whole condition, and drop `top` · fixed in round 2 · raised in round 2
- [x] (code-review) tests/test_ci_workflow.py:459: the symlink test also passes with the two `pwd -P` strings that round 2 replaced, because `pwd -P` resolves the link, and the letter-case test is gone, so putting that comparison back leaves CI green and may stop a push from the right checkout as `another checkout` on a case-insensitive filesystem (not tried on macOS); fix: restore the letter-case test beside this one, with a `Floor exceptions` line for its skip from `/baozi-plan`, and run it once on macOS, or accept the gap · false positive: the finding is real and the user accepts the gap: the symlink test would still pass with the earlier pwd -P string comparison

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) .githooks/pre-push:1: the repository has no `.gitattributes`, so a Windows clone with `core.autocrlf=true` may check out the hook and `commands.md` with CRLF, which may make every push with the hook on fail (not tried on Windows); fix: add `.githooks/* text eol=lf` and strip `\r` from the `check:` value · raised in round 1
- [ ] (code-review) .githooks/pre-push:51: the `another checkout` message names only `git push --no-verify`, so someone who renamed or moved the folder while the containers ran may push unchecked although recreating them would let the checks run; fix: also name `docker compose up` from this checkout in the message · raised in round 2
- [ ] (code-review) .githooks/pre-push:49: a failing `docker inspect`, such as for a container removed after `ps -q`, is reported as `Docker Compose failed`, so the reader looks in the wrong place; fix: say `Docker failed` in `docker_failed` · raised in round 2
- [ ] (code-review) tests/test_ci_workflow.py:214: no test makes `docker compose ps -q` or `docker inspect` fail, so removing `|| docker_failed` after `ps -q` would skip the checkout test while every test still passes; fix: let the stub set an exit code for both calls and assert that the push stops with no check run · raised in round 2

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-wiki command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- the tests of `tests/test_ci_workflow.py`, which the review did not run because `wiki/operations/commands.md` records no command for them
- the behaviour of the hook with real Git, Docker Compose, and a case-insensitive filesystem such as the macOS default, so the fixes of rounds 2 and 3 were judged by reading the code only

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
