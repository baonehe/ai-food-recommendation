---
name: baozi-open-mr
description: Commit a shipped task's work, push its branch, and create or reuse its one merge request
argument-hint: "[task-name]"
disable-model-invocation: true
---

# /baozi-open-mr [task-name]

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the name `sh .claude/scripts/task-list.sh . --newest shipped` prints. A task with no `summary.md` is not shipped yet. Say so and point at `/baozi-handover`. When `summary.md` says Kind `prototype`, report its local `prototype/<slug>` branch and option commits, then stop. Never push that branch or open an MR for it.
2. The branch is the current one. Show it, the origin remote, the target branch, and the MR title from step 4, and ask the user before anything else. Also run `sh .claude/scripts/upgrade-commits.sh .`.
3. Run `sh .claude/scripts/review-gate.sh . <task>`, `sh .claude/scripts/scope-check.sh . <task>`, and `sh .claude/scripts/test-gate.sh . <task>`. If one fails, print its output verbatim and **stop**.
4. Run `sh .claude/scripts/checkpoint.sh squash . <task>` first. The conductor commits a checkpoint after each role's step, and the script undoes them with a soft reset to the commit before the first one, which leaves their work staged for the one commit below. It rewrites nothing older than the first checkpoint, and it prints `no checkpoints` and exits 0 for a task that has none. On exit 1, print its message, keep the checkpoints, and name that in the report. Then commit what is uncommitted. Stage only the paths `sh .claude/scripts/plan-files.sh . <task>` prints and the task folder, each with `git add -A -- <path>`. Leave every other path unstaged and name it in the report, because a worktree can hold copies of uncommitted project files. A path step 3's `scope-check.sh` printed as `Written outside this task` goes on its own `Written outside this task:` line in the report, not under `Left unstaged`, and the user is asked nothing about it. Write the commit message, and the MR title in step 6, as one line that describes the change, never the task slug and never the requirement's H1. Follow the commit convention in `knowledge-base/CONVENTIONS.md` when it has one. Without one, write `<type>: <one line>`, where `<type>` is what `sh .claude/scripts/pr-shape.sh type <Kind>` prints for the Kind in `plan.md`. Feature is `feat`, fix is `fix`, refactor is `refactor`. A later commit says what it fixed.
5. Push with `git push -u origin <branch>`, and the user answers the permission prompt. The `Bash(git push *)` ask rule raises that prompt in every permission mode, `auto` included, so ask no chat question first. A project whose `settings.local.json` lists `Bash(git push *)` under `allow` gets no prompt, so the push runs on the yes of step 2. Never force, and never pass `--no-verify`. When the prompt is denied, as in a session nobody can answer, or git refuses the push, show what was returned, report `Pushed: no`, tell the user the commit is local, give them `! git push -u origin <branch>` to run, and stop before step 6. Never retry the push or change a permission rule. Once the user has pushed, `/baozi-open-mr` run again continues at step 6.
6. Find the MR with `sh .claude/scripts/git-host.sh find . <branch>`. Reuse it when one exists. Otherwise take the title from step 4, run `sh .claude/scripts/pr-shape.sh headings .`, and write the body to a temporary file outside the worktree as **MR body** below says. Then run `sh .claude/scripts/git-host.sh create . <branch> <target> "<title>" <body-file>`.
7. If `create` fails or times out, run `find` again before anything else. The MR may exist even though the call failed. Retry `create` once at most, and only when `find` still finds nothing.
8. When step 6 created the MR, post the lines of `summary.md`'s **Acceptance criteria** section as one comment. Write them under a `## Acceptance criteria` heading to a temporary file outside the worktree, then run `sh .claude/scripts/git-host.sh comment . <id> <comment-file>`. Do not post it for a reused MR, so a rerun adds no second comment. If `comment` fails, say so in the report and name the file. The MR stands.
9. Report the MR URL, the branch, the pushed commit, how many checkpoints step 4 squashed, whether the criteria comment was posted, and any path left unstaged.

## MR body

`sh .claude/scripts/pr-shape.sh headings .` prints the template's own H2 headings when the project has a `.github/pull_request_template.md` or a GitLab merge request template. Otherwise it prints the five default headings below. The body has exactly the headings it prints, as H2s, in that order, with no template guidance comment left in. Everything under them comes from `summary.md`.

| Section | From `summary.md` |
| --- | --- |
| Issue | **Why** |
| Solution | **What changed**, which names the files a reviewer must read closely |
| Danger | **Merge danger** and **Rollback** word for word, then each `- Danger:` line of **Open items** |
| Deployment | **Deployment** |
| Test Result | **Tests** with the `Waived:` line from `test-report.md`, or the reason of a skipped test step in `steps.yml`, copied word for word, **Evidence** as written with no labels added for evidence the task did not produce, then each `- Test Result:` line of **Open items** |

Under a project template, fill each heading from the `summary.md` section closest in meaning, and file each open item under the heading closest to Danger or Test Result by its prefix. A heading `summary.md` has nothing for reads `Not recorded.`. No open item is dropped.

When `upgrade-commits.sh` printed lines, the Solution section ends with one more line, `This PR also carries the Baozi upgrade to <commit>.`, where `<commit>` is the installed commit on the last line printed. Under a project template, the line goes under the heading closest to Solution. A reused MR keeps its body.

The **Acceptance criteria** list stays out of the body. Step 8 posts it.

## Rules

- **This command owns every commit of task work.** No other command or skill commits a task's changes, with four exceptions. The prototype playbook commits each option on a local `prototype/<slug>` branch and never pushes it. `/baozi-quick-change` commits and pushes its own quick task. `.claude/references/baozi-fix-ci.md` commits each CI fix, including on an active task, and asks before every push. `/baozi-fix-review feedback` commits each feedback round and asks before every push. The conductor's checkpoint commits are not task commits. They are restore points between role steps, and step 4 squashes them before this command commits.
- **A Baozi upgrade commit is expected.** One below the task's checkpoints goes into the push with the task, and the user is asked nothing about it. Any other commit on the branch that is neither the task's own nor a checkpoint is the user's to decide, so ask whether the push carries it.
- **One MR per branch.** A rerun reuses it.
- Never merge, approve, mark an MR ready, or close one.
- `summary.md` is the only source of the MR body, apart from the upgrade line above. Do not describe a change it does not record.

## Output shape

    Squashed: 4 checkpoints
    Committed: feat: export orders to Excel (3 files)
    Pushed: baozi/2026-10-15-export-excel @ 9f8e7d6
    MR: https://gitlab.example/team/app/-/merge_requests/412 (created)
    Comment: acceptance criteria posted

    Left unstaged: .claude/settings.local.json

When the push prompt is denied:

    Committed: feat: export orders to Excel (3 files)
    Pushed: no, the permission prompt was denied. The commit is local.
    Run: ! git push -u origin baozi/2026-10-15-export-excel
