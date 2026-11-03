# quick

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a small change that runs one command from the fix to the push.

## Use when

A text, style, or position change in a few lines. It changes no logic, no API, no data shape, and no test's expectation. Not when it touches logic, an API, or data, which is `fix` or `feature`.

## Chain

The quick lane steps below, started by `/b-task` or `/b-quick`.

## Steps

### In `/b-task`

Run the steps of `/b-quick` with this request, and write no requirement. Stop here.

### In `/b-quick`

1. Read the request, name the files to change, and take one yes from the user for the kind and the files.
2. Fix it.
3. Run `quick-gate.sh`. It refuses a diff over the size limits or a path outside the allowed list.
4. Test that one bug. Write a test that fails before the fix and passes after it, then run the project's tests. A visual change that no test can see gets a screenshot before and after.
5. Review the diff. The `bao-reviewer` agent reads only this diff, in a context that did not write it. An open 🔴 finding goes back to step 2.
6. Write `tasks/<date>-<slug>/summary.md` with the request, the files, the test, and the review result.
7. Commit, then push after the user's yes.

## Evidence

A test that fails before the fix and passes after it, or a screenshot pair, and no open 🔴 finding.

## Move out

`quick-gate.sh` refuses the diff. The change so far stays in the working tree. The task moves to `hotfix` if it is urgent, otherwise to `fix`, with the request already written.

## Checks

`quick-gate.sh` checks the domains and the two optional limits in `CONVENTIONS.md`, `Quick max lines` and `Quick paths`. It leaves out a test file the change adds, so a rerun after step 4 gives the same answer. A test file that already existed and was edited counts like any other path. Whether the change touches logic is judgment.

## Summary shape

What changed, the test or the screenshot pair, and the review result.

## Related

- [Task size tiers](../scripts/task-size.sh)
- [The hotfix path](../commands/b-hotfix.md)
