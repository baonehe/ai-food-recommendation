# pre-push-hook

> [!SUCCESS] Agreed
> Created `2026-12-29` · Updated `2026-12-29` · Kind `feature`

## What the client asked for

"Add a git pre-push hook to the repository, so a push that would fail the lint or type checks of CI is stopped on my machine first. It should run the check line of wiki/operations/commands.md, and say clearly when the containers are not running. A developer turns it on with one git config command, written in the setup page."

## What this actually means

A lint or type error can reach the remote today, and shows only when CI runs on a pull request or on `main` and `dev`, unless the developer remembers to run the checks by hand. After the change, a developer who opted in learns it before anything leaves their machine. When the checks cannot run because the containers are down, they are told that, and do not mistake it for a lint error.

```mermaid
flowchart TD
  A[git push with the hook on] --> B{Does the push update a branch?}
  B -->|no| C[No check · push goes through]
  B -->|yes| D{Are backend and frontend running?}
  D -->|no| E[Message names the containers · push stops]
  D -->|Compose fails| F[Message shows its error · push stops]
  D -->|yes| G{Do the files on disk match the pushed commit?}
  G -->|no| H[One warning]
  G -->|yes| I[Run the check line]
  H --> I
  I -->|a check fails| J[Output of the failing tool · push stops]
  I -->|all pass| K[Push goes through]
```

## Affected users and systems

- Developers of this repository who turn the hook on. Nothing changes for one who does not
- Git pushes from a developer's machine. The app and its API do not change

## Constraints

- C1: The hook needs only Git, a POSIX shell, and Docker with Compose on the machine, and adds no dependency
- C2: The `check:` line of `wiki/operations/commands.md` stays the source of the checks and keeps its text, since a test compares it with `ci.yml`
- C3: The hook itself edits no file and never auto-fixes

## Acceptance criteria

- [ ] AC1: With the hook on, both containers running, and all six checks passing, `git push` runs the `check:` line once and the push goes through
- [ ] AC2: When a check fails, the push stops, the remote does not move, the output of the first failing tool is shown, and the hook's own last line says that the lint or type checks stopped the push
- [ ] AC3: When Compose does not list both `backend` and `frontend` as running, no check runs and the push stops. The message says which containers are not running, names `docker compose up` and `git push --no-verify`, and does not say that a check failed. When Compose itself fails, such as with Docker off, the message says so and shows its error
- [ ] AC4: When `apps/backend` or `apps/frontend` holds uncommitted or untracked files that git does not ignore, or a commit pushed to a branch is not the checked-out one, the hook prints one warning before the checks that they read the files on disk. The warning alone does not stop the push
- [ ] AC5: A push that updates no branch, such as one that only deletes branches or pushes tags, runs no check and works with the containers down
- [ ] AC6: In a fresh clone the hook is off until the developer runs one `git config` command, and no other step is needed after it
- [ ] AC7: When the `check:` line changes, the next push runs the new line with no edit to the hook. When the line is missing or empty, the push stops and the message names the page
- [ ] AC8: `wiki/operations/setup.md` holds the command, what the hook does, how to skip it once, how to turn it off, and that personal hooks in `.git/hooks` stop running while it is on
- [ ] AC9: AC1 to AC5 and AC7 each have an automated test that CI runs

## Out of scope

- Tests, the production build, and codegen drift. A push can pass the hook and still fail CI on them
- A pre-commit hook, auto-fixing, or enforcing the hook for everyone
- Starting the containers from the hook
- Checking the exact pushed commits in a separate checkout
- A linked git worktree, whose files the containers do not mount

## Areas of concern

- K1: The checks read the files on disk, not the pushed commits · Owner: the project owner · Resolved: warn and go on, as AC4 says
- K2: Containers that run but are still installing dependencies can make a tool fail · Owner: the project owner · Resolved: accepted, the tool's own error is shown

## Open questions

## Questions asked

- What does done look like? A push stops when lint or types fail, and a clear message shows when the containers are not running. Source: the request
- How does a developer turn it on? With one `git config` command, written in the setup page. Source: the request
- Q1: Does a push stop when the containers are down? Yes. `git push --no-verify` pushes without the checks
- Q2: What happens when the files on disk differ from the pushed commits? The hook warns and goes on
- Q3: Who asked, why now, and is there a deadline? The project owner, who does not want to wait for CI to learn of a lint or type error. No deadline
- Q5: AC3 named a missing `.env` as a Compose failure, but Compose only warns and still lists the containers. Is the example dropped? Yes. With `.env` missing and the containers running, the checks run as usual
- Q6: Does a push of a tag run the checks? No. Only a push that updates a branch does, because CI does not run on tags. AC4 and AC5 say so

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [Commands](../../operations/commands.md)
- [Setup](../../operations/setup.md)
