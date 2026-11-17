# quick

Created: 2026-10-18 · Updated: 2026-11-06

The playbook for a small change that runs one command from the fix to the push.

## Use when

A text, style, or position change in a few lines. It changes no logic, no API, no data shape, and no test's expectation. Not when it touches logic, an API, or data, which is `fix` or `feature`.

## Chain

The steps of `/baozi-quick-change`, started by `/baozi-task` or `/baozi-quick-change`.

## Steps

### In `/baozi-task`

Run the steps of `/baozi-quick-change` with this request, and write no requirement. Stop here.

### In `/baozi-quick-change`

Follow `.claude/skills/baozi-quick-change/SKILL.md`.

## Evidence

A test that fails before the fix and passes after it, or a screenshot pair, and no open 🔴 finding.

## Move out

`quick-gate.sh` refuses the diff. The change so far stays in the working tree. The task moves to `hotfix` if it is urgent, otherwise to `fix`, with the request already written.

## Checks

`quick-gate.sh` reads `max-files` and `sensitive-domains` from `.claude/switches.yml`, with defaults from `.claude/templates/switches.yml`. An empty `max-files` sets no file limit, and empty `sensitive-domains` allows every domain. The project override survives upgrades. The gate also checks the two optional limits in `CONVENTIONS.md`, `Quick max lines` and `Quick paths`. It leaves out a test file the change adds, so a rerun after the test is written gives the same answer. A test file that already existed and was edited counts like any other path. Whether the change touches logic is judgment.

## Summary shape

What changed, the test or the screenshot pair, and the review result.

## Related

- [Task size tiers](../scripts/task-size.sh)
- [The hotfix path](../skills/baozi-hotfix/SKILL.md)
