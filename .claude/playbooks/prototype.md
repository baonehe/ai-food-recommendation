# prototype

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a design choice settled by options built in a temporary worktree. Their commits stay on a local prototype branch, outside the project branch.

## Use when

A design choice that is cheaper to try than to argue, such as two layouts for one screen. Not when the choice is made and the work is to build it, which is `feature`.

## Chain

`/baozi-task`, then a temporary git worktree. It ends in `summary.md`.

## Steps

### In `/baozi-task`

Pick a short slug without a stop, run `sh .claude/scripts/task-new.sh --kind prototype . <slug>`, and write no requirement. Then:

1. Name the question, then sort it as UI or logic. UI asks how something should look and gets options on the real page. Logic asks whether a state or behaviour is right and gets an offline state page. A behaviour or timing question that needs no state page gets the smallest script that prints what it observes. Choose 3 options by default and at most 5. Change the layout, information order, or main action between options. A change only to colour or words is not another option.
2. Create `prototype/<slug>` as a local branch from the task's starting commit, and a temporary worktree on that branch outside the project directory. This is the one exception to `/baozi-open-mr` owning every commit. Each prototype option must be committed locally before the worktree is removed. Do not push these commits.
3. Build and inspect each option in the worktree.
   - For UI, put every option on the real page and select it with `?variant=<label>`. Use a new empty page only when no real page exists. Share one floating switcher at the bottom. It has previous and next arrows and the current option's label, updates `?variant=` so reloads and shared links keep the option, handles arrow keys except while focus is in an input, and is absent from production builds.
   - For logic, use `baozi-html-page` to make one offline HTML file. Put the pure logic module in its own script. Add a state panel whose fields use domain labels, one labelled button per action, and tabs for the happy path, a hard edge case, and a forbidden action. For a behaviour or timing script, keep only the code needed to print the observation.
   - Commit each option separately with a name that identifies A, B, or C, and record its commit ID. Capture a screenshot on the real page or the state page, or the script output, plus what the option proves, in the task folder.
4. Run `sh .claude/scripts/task-doc.sh . <task-name> prototype-summary` and fill `summary.md`. Name the local `prototype/<slug>` branch, every option's commit ID and evidence, the chosen option, and the reason. For a logic page, name the commit that holds the pure module. The branch remains available for inspection after the worktree is removed.
5. Remove the clean worktree with `git worktree remove <temp-dir>`. Keep the local branch and its commits. Run `sh .claude/scripts/no-change-check.sh . <task-name>` in the project checkout. If it refuses, undo each change it names before going on.

Report the slug, the decision, and the path of `summary.md`. Stop here.

## Evidence

The decision in `summary.md`, the local prototype branch and option commits, with screenshots or output for each.

## Move out

The decision is to build. Start a new `feature` task through `/baozi-task`. In its plan, point **Patterns to mirror** at the prototype branch, pure-module commit, and path. The feature rewrites that logic in the project with tests instead of copying untested prototype code.

## Checks

`no-change-check.sh` refuses any change outside the task folder made since `task-new.sh` started the task, so changes that were already in the working tree do not count. The decision is judgment.

## Summary shape

The question and its UI or logic kind, the local branch, each option's commit and evidence, what the sketch showed, the pure-module commit when one exists, and the decision.

## Related

- [The task command](../skills/baozi-task/SKILL.md)
- [The investigation playbook](investigation.md)
