---
tier: required
---
# Workflow

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Where work comes from, and who assigns it
<!-- kb:round A -->
<!-- A1. Where does work come from: Plane, Jira, GitHub issues, Slack, or
     client email? Who assigns it, and who agrees the requirement?
     Evidence: .claude/plane.yml, .github/ISSUE_TEMPLATE/
     A3. Is work logged or estimated, and where?
     Evidence: none
     Example: Plane project SHOP. The PM assigns, the tech lead agrees the
              requirement. Hours are logged on the Plane work item -->

## Which states a ticket moves through, and who moves it
<!-- kb:round A -->
<!-- A2. Which states does a ticket pass through? Which may a developer
     move, and which belong to someone else?
     Evidence: the Plane states, when the Plane MCP tools are present
     Example: Todo, In progress, In review, Done. The developer moves it to
              In progress and to In review when the pull request opens.
              The reviewer moves it to Done after merge -->

## Which tests run at each step of the code loop
<!-- kb:round B -->
<!-- Name the step, not the command. The commands live in
     operations/commands.md, and the steps before a pull request or a
     handover live in the Handover checklist of TESTING.md.
     B1. Is a failing test written before the code? Which kinds of change
         skip it? Evidence: TESTING.md
     B2. After code, which tests run, the related ones or the full suite?
         What command runs the related ones? Evidence:
         operations/commands.md, scripts in package.json or a Makefile
     B3. What is a full system run in this project, and when is it
         required? Evidence: docker-compose.yml, an e2e folder,
         knowledge-base/features/
     B4. After fixing a finding from the internal review, which tests run
         again? Evidence: none
     B5. At which step does a failing test block the next step, and where
         does it only warn? Evidence: required checks in CI files
     Example: After code | related tests | changed module | no | yes
              Full system run: docker compose up, then npm run e2e -->

| Step | Tests run | Scope | Full system run | Blocks |
| --- | --- | --- | --- | --- |
| Before code | | | | |
| After code | | | | |
| After a review fix | | | | |
| After a feedback fix | | | | |

Full system run: ____

## Branch, commit, and pull request rules
<!-- kb:round C -->
<!-- C1. Base branch, branch names, and commit message style.
     Evidence: sh .claude/scripts/base-ref.sh . for the base, git log for
     the commit style. Ask the user for the branch names
     C2. Which branch does a pull request target? Evidence: none
     C3. Who reviews, how many approvals, and who merges?
     Evidence: CODEOWNERS
     C4. After review, does a fix add a commit or rewrite history with a
     force-push? Evidence: none
     Example: Base dev. Branches feature/SHOP-123-short-name. Conventional
              commits. Pull requests target dev, one approval from the
              tech lead, who merges with a squash. A review round adds a
              commit, never a force-push -->

## Where the code goes after merge, and who deploys it
<!-- kb:round C -->
<!-- C5. Where does merged code go, who deploys it, and when? Production
     access in SCOPE.md says whether we can deploy; this section says the
     path.
     Evidence: deploy jobs in CI files
     Example: A merge to dev deploys staging. The tech lead deploys to
              production from a release tag every Friday -->

## What done means for one task
<!-- kb:round C -->
<!-- C6. Is a task done when merged, deployed to staging, passed by QA, or
     accepted by the client? Evidence: none
     Example: Merged, deployed to staging, and passed by QA there -->

## Where feedback arrives, and what each kind triggers
<!-- kb:round D -->
<!-- D1. Where does feedback arrive: a GitHub pull request, a GitLab merge
     request, Slack, Zalo, Teams, or email? Who may send it?
     Evidence: the origin URL in .git/config
     D2. Does the default table below fit the team? Which row changes?
     When the user keeps it, copy it out of this comment under the
     heading. A table left in the comment does not count as an answer.
     D3. After how many feedback rounds without an end, and to whom, is it
     escalated? Evidence: none

     Default table. Every channel goes through the same table.
     | Kind | New test first | Run locally | Full system run |
     | --- | --- | --- | --- |
     | Style, naming, comment, small refactor | No | Lint and the tests of the changed files | No |
     | Logic bug | Yes, one that fails before the fix | Related tests per row, the full suite once per round | When the fix affects a feature |
     | Behavior or requirement change | Change the existing test | Related tests per row, the full suite once per round | When the fix affects a feature |
     | Question or disagreement | No | Nothing. Reply to the comment | No |

     A feature has a page under knowledge-base/features/. A fix affects it
     when a changed file sits behind one of its entry points or the fix
     changes its behavior. Keep the task's Features to verify entries and
     add each newly affected feature. A behavior change updates the task's
     requirement.md before the code. Each review round adds a commit, and
     each comment gets a reply with that commit's hash.

     Example: Pull request comments and the project Slack channel, from the
              tech lead and QA. After three rounds, ask the tech lead -->

## Where progress and blockers are reported
<!-- kb:round E -->
<!-- E1. Where are progress and blockers reported, to whom, and how often?
     Evidence: none
     Example: The project Slack channel, a daily update at 17:00. A
              blocker goes to the tech lead at once -->

## What an agent never does alone
<!-- kb:round E -->
<!-- E2. What may an agent never do alone? Evidence: permissions in
     .claude/settings.local.json and .claude/settings.json. The settings
     enforce; this section records the team rule
     Example: Push to main, merge, deploy, move a ticket to Done, or
              message the client -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
