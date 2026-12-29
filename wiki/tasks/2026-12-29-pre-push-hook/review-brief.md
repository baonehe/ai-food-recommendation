# Review brief of pre-push-hook

> [!NOTE] Draft
> Created `2026-12-29` · Updated `2026-12-29` · Round `4`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

A developer who turns on the new `.githooks/pre-push` hook has a branch push stopped on their own machine when the lint or type checks fail, or when the hook cannot run them on this checkout.

```mermaid
flowchart TD
  A["git push with the hook on"] --> B{"Does the push update a branch?"}
  B -->|no| P["No check, push goes through"]
  B -->|yes| C{"check: line in commands.md?"}
  C -->|missing or empty| S["Push stops with a pre-push message"]
  C -->|yes| D{"backend and frontend running?"}
  D -->|no, or Docker fails| S
  D -->|yes| E{"Containers started from this folder?"}
  E -->|no, or inspect fails| S
  E -->|yes| F{"Files on disk match what is pushed?"}
  F -->|no| W["One warning"]
  F -->|yes| R["Run the check: line"]
  W --> R
  R -->|a check fails| S
  R -->|all pass| P2["Push goes through"]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Can a push that passes the hook still fail CI? → Yes · The hook runs only the lint and type line and reads the files on disk, while `ci.yml` also runs the tests, the build, and the codegen drift check on the pushed commit.
- Can the hook pass a push by checking another clone's files? → No · It compares the folder label of each running `backend` and `frontend` container with the current folder, and stops when they are not the same folder, as tested with a stub `docker`.
- (!) Does pushing someone else's branch run their code? → Yes · The hook and the `check:` line come from the checked-out branch, and `setup.md` tells the developer to read both first or to use `git push --no-verify`.
- (!) Would CI catch a return to the old folder comparison? → No · The symlink test also passes with two `pwd -P` strings, the letter-case test is gone, and this finding is still open in `review.md`.
- (!) Has the hook been run against the real containers? → Not recorded · The Live check of `test-report.md` is empty, although `plan.md` asked for one push by hand, and `PrePushHookTest` replaces `docker` with a stub.
- (!) Is there a recorded test run of the final code? → Not for this file · `test-report.md` counts 23 tests in `tests/test_ci_workflow.py`, which now holds 26, and the later full-check runs cover only the backend and frontend tests.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### A tracked hooks folder

Git runs a script at set points of its work, and by default looks for it in `.git/hooks`, which is not part of the repository. The setting `core.hooksPath` points Git at another folder, so a script can be committed and shared while each developer still chooses whether to run it.

The new hook is `.githooks/pre-push`. A developer turns it on with `git config core.hooksPath .githooks` and off with `git config --unset core.hooksPath`. While it is on, the hooks in `.git/hooks` do not run.

### Reading what is being pushed

Before a push, Git gives the `pre-push` hook one line on standard input for each ref: the local name, the local object id, the remote name, and the remote object id. A deletion has a local id of all zeros. The local name is written as the developer typed it, so it can hold spaces.

The hook drops fields from the front until three are left, so a name such as `HEAD@{1 hour ago}` does not shift the columns. It keeps only remote names under `refs/heads/` with a non-zero id, and exits 0 at once when none is left. It runs the `check:` line with `</dev/null`, so no check reads that input.

### Asking Compose where a container came from

Docker Compose names a project after its folder by default, so two clones with the same folder name look like one project. Each container carries a label, `com.docker.compose.project.working_dir`, with the folder it was started from. The shell test `-ef` says whether two paths lead to the same folder, whatever their spelling.

The hook first asks `docker compose ps --status running --services` for `backend` and `frontend`, comparing whole lines. It then reads the label of each of their containers with `docker inspect` and stops with `another checkout` when `[ ! "$folder" -ef . ]` is true.

### A stub program on PATH

A test can put a small script with the name of a real program first on `PATH`. The code under test then calls the script, which records each call and answers as the test asks.

`PrePushHookTest` does a real `git push` between two temporary repositories with a stub `docker`. The stub sets which services run, which folders the labels name, and which check fails. This lets CI run these tests before it starts any container, and it cannot show a change in what the real Compose prints.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

A developer who opts in learns of a lint or type error before the push leaves their machine, and nothing changes for one who does not.

```mermaid
flowchart LR
  subgraph Before
    A1["git push"] --> A2["Remote moves"]
    A2 --> A3["CI finds the lint or type error on a pull request, main, or dev"]
  end
  subgraph After
    B1["git push with the hook on"] --> B2["check: line runs locally"]
    B2 -->|fails| B3["Remote does not move, fix first"]
    B2 -->|passes| B4["Remote moves, CI runs as before"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- The checks read the files on disk, so an uncommitted fix can let a push pass that CI then fails. The only sign is one warning, which looks at changes in `apps/backend` and `apps/frontend` and at the pushed commit ids.
- A branch push stops whenever the containers are down, until they are started or the developer uses `--no-verify`.
- A linked worktree or a second clone cannot run the checks against containers of the first checkout. This stop was added in review round 1 and is not in the outcome table of `plan.md`.
- The hook has no timeout, so a Docker that hangs also hangs the push.
- Containers that are still installing dependencies can make a tool fail although they count as running.
- A push from a branch without `.githooks/` runs no check and prints nothing.
- The `check:` line now has two readers, `sed` in the hook and `command_line` in the tests, which must keep agreeing.
- Open suggestion, not tried on Windows: with no `.gitattributes`, a checkout with CRLF line endings may break the hook.
- Open suggestions on messages and tests: the `another checkout` message does not mention `docker compose up`, a failing `docker inspect` is reported as a Compose failure, and no test makes `ps -q` or `inspect` fail.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-29: Stop the push when the containers are down, with `git push --no-verify` as the way past.
- 2026-12-29: Warn and go on when the files on disk differ from the pushed commits.
- 2026-12-29: Run the checks only for a push that updates a branch, not for a tag, because CI does not run on tags.
- 2026-12-29: Accept that running containers may still be installing, and show the tool's own error.
- 2026-12-29: Drop the missing `.env` example from AC3, because Compose only warns and the checks run as usual.
- 2026-12-29: Leave the hook unstaged during the build, so the test checks the file on disk and checks the tracked mode 100755 only once Git tracks it.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A shared, opt-in `pre-push` hook suits checks that need the developer's own running tools and should fail before CI does.
- **Where it stops.** It is not a gate: anyone can leave it off or pass `--no-verify`, and it checks the working folder, not the commit, so CI stays the authority.
- **To practise.** Replace `"$folder" -ef .` with a comparison of two `pwd -P` strings, run `test_this_checkout_reached_through_a_symlink_runs_the_checks`, and see that it still passes.

Keywords: `core.hooksPath` · `pre-push` · `test -ef`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [The review](review.md)
- [The requirement](requirement.md)
- [The plan](plan.md)
- [The test report](test-report.md)
