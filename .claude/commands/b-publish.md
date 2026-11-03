---
name: b-publish
description: Commit a shipped task's work, push its branch, and create or reuse its one merge request
argument-hint: "[task-name]"
disable-model-invocation: true
---

# /b-publish [task-name]

Publishes the named task, or the task of this batch worktree, or the newest `shipped` entry.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the task `sh .claude/scripts/batch-store.sh here .` prints, otherwise the newest `shipped` entry from `sh .claude/scripts/task-list.sh .`. A task with no `summary.md` is not shipped yet. Say so and point at `/b-ship`. When `summary.md` says Kind `prototype`, report its local `prototype/<slug>` branch and option commits, then stop. Those commits are the one exception to this command owning task commits. Never push that branch or open an MR for it.
2. Find the authorization. When `sh .claude/scripts/batch-store.sh here .` exits 0, the user authorized this batch to commit, push the task branch without force, and create or update its MR, so go on without asking. Read the branch and the target with `sh .claude/scripts/batch-store.sh get <batch-dir> <task> branch` and `sh .claude/scripts/batch-store.sh get <batch-dir> batch target`. Otherwise the branch is the current one. Show it, the origin remote, the target branch, and the MR title from step 4, and ask the user before anything else.
3. Run `sh .claude/scripts/review-gate.sh . <task>`, `sh .claude/scripts/scope-check.sh . <task>`, and `sh .claude/scripts/test-gate.sh . <task>`. If one fails, print its output verbatim and **stop**.
4. Commit what is uncommitted. Stage only the paths `sh .claude/scripts/plan-files.sh . <task>` prints and the task folder, each with `git add -A -- <path>`. Leave every other path unstaged and name it in the report, because a worktree can hold copies of uncommitted project files. Write the commit message, and the MR title in step 6, as one line that describes the change, never the task slug and never the requirement's H1. Follow the commit convention in `knowledge-base/CONVENTIONS.md` when it has one. Without one, write `<type>: <one line>`, where `<type>` is what `sh .claude/scripts/pr-shape.sh type <Kind>` prints for the Kind in `plan.md`. Feature is `feat`, fix is `fix`, refactor is `refactor`. A later commit says what it fixed.
5. Push. In a batch worktree, run `sh .claude/scripts/batch-push.sh .`, which pushes only the task's recorded branch and records the time and the head. Anywhere else, run `git push -u origin <branch>`, and the user answers the permission prompt. Never force, and never pass `--no-verify`. If the push is refused, show git's message and stop.
6. Find the MR, in order: the `mr` recorded for the task, then `sh .claude/scripts/batch-provider.sh find . <branch>`. Reuse it when one exists. Otherwise take the title from step 4, run `sh .claude/scripts/pr-shape.sh headings .`, and write the body to a temporary file outside the worktree as **MR body** below says. Then run `sh .claude/scripts/batch-provider.sh create . <branch> <target> "<title>" <body-file>`.
7. If `create` fails or times out, run `find` again before anything else. The MR may exist even though the call failed. Retry `create` once at most, and only when `find` still finds nothing.
8. When step 6 created the MR, post the lines of `summary.md`'s **Acceptance criteria** section as one comment. Write them under a `## Acceptance criteria` heading to a temporary file outside the worktree, then run `sh .claude/scripts/batch-provider.sh comment . <id> <comment-file>`. Do not post it for a reused MR, so a rerun adds no second comment. If `comment` fails, say so in the report and name the file. The MR stands.
9. In a batch, record the result with `sh .claude/scripts/batch-store.sh set <batch-dir> <task> mr=<id> mr_url=<url> head=$(git rev-parse HEAD)`.
10. Report the MR URL, the branch, the pushed commit, whether the criteria comment was posted, and any path left unstaged.

## MR body

`sh .claude/scripts/pr-shape.sh headings .` prints the template's own H2 headings when the project has a `.github/pull_request_template.md` or a GitLab merge request template. Otherwise it prints the five default headings below. The body has exactly the headings it prints, as H2s, in that order, with no template guidance comment left in. Everything under them comes from `summary.md`.

| Section | From `summary.md` |
| --- | --- |
| Issue | **Why** |
| Solution | **What changed**, which names the files a reviewer must read closely |
| Danger | **Merge danger** and **Rollback** word for word, then each `- Danger:` line of **Open items** |
| Deployment | **Deployment** |
| Test Result | **Tests** with the `Waived:` line from `test-report.md` copied word for word, **Evidence** as written with no labels added for evidence the task did not produce, then each `- Test Result:` line of **Open items** |

Under a project template, fill each heading from the `summary.md` section closest in meaning, and file each open item under the heading closest to Danger or Test Result by its prefix. A heading `summary.md` has nothing for reads `Not recorded.`. No open item is dropped.

The **Acceptance criteria** list stays out of the body. Step 8 posts it.

## Rules

- **One MR per branch.** Never create a second one. A rerun reuses the first.
- Never merge, approve, mark an MR ready, or close one.
- Never push with `--force` or `--no-verify`.
- `summary.md` is the only source of the MR body. Do not describe a change it does not record.
- Never put the acceptance-criteria list in the body.
- Never write inside `.claude/`.

## Output shape

    Committed: feat: export orders to Excel (3 files)
    Pushed: baoos/2026-10-15-export-excel @ 9f8e7d6
    MR: https://gitlab.example/team/app/-/merge_requests/412 (created)
    Comment: acceptance criteria posted

    Left unstaged: .claude/settings.local.json
