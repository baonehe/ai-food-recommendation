# github-actions-ci

> [!NOTE] Draft
> Created `2026-11-11` · Updated `2026-11-11` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

<!-- To pause this task, add a line here that starts with "On hold:" and gives
     the reason. task-list.sh then reports it as on-hold. Delete the line to
     resume. -->

<!-- A task that must wait for other task summaries has one line:
     Blocked by: <task-name>, <task-name>
     task-list.sh keeps it blocked until every named task has summary.md.
     Keep this as text when syncing to Plane. -->

<!-- A task started from a bug in Plane has a line here that starts with
     "Source:" and gives the identifier, such as AIPER-12. Write it as a line
     of its own with nothing after the identifier, because intake-check.sh
     finds the task by that whole line. -->

## What the client asked for

CI on GitHub Actions. From `AI-Food-Recommendation-Engineering-Playbook.md` Step 1.5: "CI chạy lint, type check, test và build" (CI runs lint, type check, tests and build). The repo has no `.github/workflows/` yet.

Base the commands on `knowledge-base/operations/commands.md` (the `check:` and `full suite:` lines).

## What this actually means

GitHub Actions runs the `check:` and `full suite:` lines from `knowledge-base/operations/commands.md` on every pull request and every push to main.

Those lines use `docker compose exec`, and the full suite reads `app_meta`, so the workflow starts the Compose stack from `.env.example` first.

The acceptance criteria also include a frontend production build and a codegen match. Both are open below, and a no removes that criterion.

This is the CI work `2026-11-03-walking-skeleton` left for a later task. The four slices of that task stay as they are.

## Acceptance criteria

- [ ] A file under `.github/workflows/` runs on every pull request and on every push to main.
- [ ] The workflow starts the db, backend, and frontend services from the variables in `.env.example`. The workflow file holds no production database URL and no API key.
- [ ] The workflow runs the `check:` line from `knowledge-base/operations/commands.md`. When that command exits non-zero, the workflow run fails.
- [ ] The workflow runs the `full suite:` line from the same file. When that command exits non-zero, the workflow run fails.
- [ ] The workflow runs those two lines as written in `commands.md`. When a line cannot run in GitHub Actions as written, this task updates that line, and the workflow runs the updated line with the stack up.
- [ ] A workflow run on the tree this task ships ends in success.
- [ ] The workflow runs the frontend production build inside the frontend service and fails the run when that build exits non-zero. The build script in `apps/frontend/package.json` runs next build. `commands.md` records that command and `.next/` as its output path.
- [ ] The workflow fails the run when a fresh codegen against the running backend would change `apps/frontend/src/gql/graphql.ts`.
- [ ] `knowledge-base/CONVENTIONS.md` says the workflow runs the `check:` line. `knowledge-base/TESTING.md` says the workflow runs the `full suite:` line. The same sections do not say that no workflow runs those commands.

## Out of scope

- Everything listed under Out of scope in `2026-11-03-walking-skeleton`, except CI with GitHub Actions
- GitHub branch protection, rulesets, and required status checks
- Changing the user the Compose services run as
- The GraphQL schema, the home page, and the existing tests

## Open questions

- Does this task add a frontend production build? `apps/frontend/package.json` has no build script, and `commands.md` keeps `command: none` because `2026-11-03-operations-commands` left that command to the deploy task. Yes keeps the production-build criterion above.
- Does the workflow fail when a fresh codegen would change `apps/frontend/src/gql/graphql.ts`? `2026-11-03-frontend-typed-query` left that check to the CI task. Yes keeps the codegen criterion above.
- Does branch protection stay out of this task? Project-wide rule 6 says nobody merges while CI fails, and that switch lives in GitHub settings. Yes leaves it under Out of scope. The owner turns the checks on after the workflow exists.

## Questions asked

- Hypothesis at the start: the owner wants a workflow that runs the recorded check and full suite commands. Confidence 85. Build, the codegen match, and branch protection were below 70, and they stayed open.
- Who asked, and what problem are they solving? This run, for the project owner to agree. Step 1.5 has no CI yet, so a change can merge with no lint, type check, test, or build. Source: the request, and `AI-Food-Recommendation-Engineering-Playbook.md` Step 1.5.
- Kind? `feature`, because this adds a workflow the repository does not have. Source: `.claude/playbooks/feature.md` Use when, and `.github/` holding only `pull_request_template.md`.
- What does done look like for lint, types, and tests? The workflow runs the `check:` line and the `full suite:` line. Source: the request, and `knowledge-base/operations/commands.md` on main after pull request 15.
- Which commands are already chosen? The `check:` line runs Ruff, Ruff format, mypy, ESLint, Prettier, and tsc. The `full suite:` line runs Pytest and Vitest. Both go through Compose. Source: `commands.md`, shown before the rounds.
- Why must the workflow start Compose? The `check:` prose says that line needs the containers from `docker compose up`. `apps/backend/tests/test_app_info.py` reads `app_meta`. Source: those two files.
- Where does a build command live? Nowhere yet. `apps/frontend/package.json` has no build script, and the production-build command line is `none`. Left open.
- Who owns the codegen match? `2026-11-03-frontend-typed-query` put it on the CI task. Left open, with yes as the proposed answer.
- Who turns on required checks? Left open. Proposed answer: yes, the owner does it in GitHub after this task, and branch protection stays out of scope. Source: playbook project-wide rule 6, and pull request 16, which says no required check is configured.
- What is out of scope? Deploy, the production Dockerfile, and the product work already listed on the walking skeleton, plus the container user and branch protection under the proposed answer. Source: `2026-11-03-walking-skeleton` requirement. Pull request 16 keeps the backend container as root.
- Deadline or constraint? No deadline was stated. The playbook allows at most one or two new technologies in a phase. This task adds GitHub Actions, which the Stack section already names. Source: the playbook, shown before the rounds.
- Is this a slice of `2026-11-03-walking-skeleton`? The four slices are shipped or learned, and that requirement left CI as later work. This task is that later work. Source: `task-list.sh` and that requirement.
- What did pull request 16 change in the command lines? The `check:` and `full suite:` lines stay as they are on main. The branch is `cursor/operations-followups-3011` and the pull request is still open. Source: the pull request diff.
- What did pull request 16 change in the docs and plans? CONVENTIONS and TESTING name the real config and suites, and say no workflow runs them. The plans name `final-check.sh`. No script reads the `full suite:` line. This task replaces only the sentences that say no workflow runs the commands. Source: the pull request diff.
- May the command lines change? Yes, when GitHub Actions cannot run them as written. `docker compose exec` on those lines has no `-T`, and Actions has no terminal. One updated line has to keep working from the project root with the stack up. Source: `commands.md`.

## Recorded rules checked

- None: `knowledge-base/` has no `domain/` page.
- `knowledge-base/GLOSSARY.md`: no word in the request is one of its terms. No conflict.
- `knowledge-base/decisions/2026-11-03-use-graphql.md`: the app API stays GraphQL served by Strawberry. This task adds no API. No conflict.
- `knowledge-base/CONVENTIONS.md`: GitHub Actions is the planned runner for the linters, and no secret is committed. The page still says no formatter config exists. Pull request 16 corrects that. No conflict with the secret rule.
- `knowledge-base/TESTING.md`: the page says the suite runs in GitHub Actions and that nobody may waive a failing check. No workflow file exists, so the first claim is ahead of the repo. Pull request 16 rewrites it. No conflict with the waiver rule. Enforcing it with branch protection is an open question.
- `knowledge-base/SCOPE.md`: the product deploys to Vercel and Render, and no deployment exists. Deploy stays out of this task. No conflict.
- `2026-11-03-operations-commands` requirement: a production build command belongs to the deploy task, and `command: none` stays. The production-build criterion conflicts with that line. Named under Open questions.
- `2026-11-03-frontend-typed-query` requirement: a CI check that the generated file matches the schema belongs to the CI task. The codegen criterion is that item. No conflict.
- `2026-11-03-walking-skeleton` requirement: CI with GitHub Actions is later work, outside that task. This task is that work. No conflict.
