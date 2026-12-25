# Summary of dish-page-title

> [!NOTE] Draft
> Created `2026-12-25` · Updated `2026-12-25` · Kind `feature` · Risk `low`

<!-- `baozi task-advance` writes the status line from state.yml, Merged once the
     PR is merged, which closes the task. Set Updated whenever this file
     changes. -->

## What changed
<!-- Two or three sentences for the reviewer on the approach, with the main
     technology or library and why it was chosen. One compact sketch may replace
     part of them when it helps: pseudocode, a call tree, a component tree, a
     file tree, Mermaid, or a diff of one of them. Then name the files or
     decisions a reviewer must read closely. For a debugged task, copy
     progress.md's Correct hypothesis line here. -->

The state that shows a dish now renders `<title>{name} · baozi-food</title>` beside its heading in `apps/frontend/src/app/dishes/[id]/page.tsx`. React 19 moves it into the head and removes it when the state ends, so the tab follows what the page shows with no effect or flag. Read closely that one line: it relies on the title React mounts last standing in front of the one of the root layout.


## Why
<!-- The requirement's problem in one to three sentences: who is affected and
     what happens if it stays unfixed. Add the task or ticket link when the
     requirement has one. -->

Every tab of the product was titled "baozi-food", so a person with several dishes open could not tell which tab held which dish.


## Acceptance criteria
<!-- Every criterion from requirement.md, one line each, ticked, in the shape
     `- [x] AC<n>: <criterion> · Evidence: <test name, command output, or path>`.
     summary-check.sh refuses an id of requirement.md with no ticked line and
     Evidence. A requirement whose criteria have no ids is checked by the
     number of lines instead. -->

- [x] AC1: For an existing dish, once the page shows its name, the tab title reads "<name> · baozi-food", such as "Phở bò · baozi-food" · Evidence: `titles the tab with the dish's name and the product's name` in `page.test.tsx`, and `dish page, an existing dish` in `live/dev.log` and `live/production.log`
- [x] AC2: While the page shows "Loading…", an error text, or the text for a dish that does not exist, the tab title reads "baozi-food". The title follows what the page shows, so it also reads "baozi-food" while the page asks again after a failure, and never holds the name of a dish opened earlier in the same tab · Evidence: `keeps the title baozi-food while the page shows no dish`, `keeps the title baozi-food while it asks again after a failure`, `drops the name of the dish shown before while another dish loads`, and `dish page, a dish that does not exist` in `live/dev.log` and `live/production.log`
- [x] AC3: Two tabs open on two dishes with different names show two different titles, each starting with its own dish's name · Evidence: `gives two dishes two titles that start with their own names`, and `dish page, a second dish in a second tab` in `live/dev.log` and `live/production.log`
- [x] AC4: The home page's tab title reads "baozi-food", also once it is shown after a person follows "Back to home" from a dish's page · Evidence: `gives the title back when the page is left`, and `dish page, Back to home` in `live/dev.log` and `live/production.log`
- [x] AC5: The route table of `docs/technical-design.md` says the dish page titles the tab with the dish's name · Evidence: `test_the_documents_hold_the_dish_page`, 9 tests of `tests/test_ci_workflow.py` pass


## Tests
<!-- The exact command run and its result, then what was not tested and why,
     or "Nothing left untested." -->

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 384 tests: 304 backend, 80 frontend
- `python3 tests/test_ci_workflow.py`: 9 pass, 0 fail
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- The full check ran at 2026-12-25T02:28:56Z, and the code is unchanged since
- Not tested: what a screen reader speaks, and the deployed Vercel site


## Evidence
<!-- Copy only the kinds test-report.md holds: Base run, Measurement with Before
     and After, Visual diff or a before-and-after screenshot pair, and Live
     check. Name the exact command or evidence path. Write None recorded when
     the report holds none of them. -->

Live check:

- Not verified: no verify- skill in .claude/skills for the screen; the browser drives of the implement step are in wiki/tasks/2026-12-25-dish-page-title/live/dev.log and live/production.log, outside this live check

Browser drives of the implement step, on `next dev` against the running containers and on a local production build against a fake API: every line passes in `wiki/tasks/2026-12-25-dish-page-title/live/dev.log` and `live/production.log`, run with `live/drive.mjs`.


## Merge danger
<!-- Copy plan.md's Blast radius word for word, including None. -->

None: the page exports nothing another file imports, and the root layout, its metadata, and the home page are not in the file list. No code or test in `apps/frontend/src` reads the document's title.

One dependent outside our code changes its behavior. The route announcer of Next.js speaks the title to screen readers when it differs from the title at the navigation before. Every title is the same today, so it stays silent. After this change it speaks the dish's title when a person goes Forward to a dish.


## Handover checklist
<!-- From the Handover checklist in TESTING.md, each ticked. -->

## How to check
<!-- summary:optional
     The line `summary-sections.sh --how-to-check <project-dir> <task>` prints,
     unchanged. It says what the reviewer does at this task's risk. An older
     summary.md without this section still passes summary-check.sh. It stays
     out of the PR body. -->

- Low risk: read **What changed** and **Evidence**.


## Decisions made without asking
<!-- The lines from Decisions made without asking in progress.md, or "None."
     when it holds none. -->

- The live check returns to the dish with the browser's Back button, not Forward. "Back to home" adds a history entry, so no dish is ever ahead of the home page and Forward is disabled there. Back reaches the same cached dish, which is the risk the plan named. Forward is still driven, from the dish to the home page. The live drive names are `dish page, Back to home then browser Back`, `dish page, browser Forward to the home page`, and `dish page, browser Back after Forward`, in place of the plan's `dish page, Back to home then Forward`. To undo, change the plan's step and `live/drive.mjs`.
- The first red run of item 1 in `red.tsv` matched no test file, because of its path filter. The second row is the real failing run.
- The tests other than the first were written after the code, in the order the plan set. Each of the six that depend on the title was seen to fail with the `<title>` line removed.


## Wiki updates
<!-- Every patch applied, skipped, or deferred, or "none" if there were no
     gaps. Record skipped and deferred ones here so the next task can pick
     them up. -->

none


## Rollback
<!-- Open with One-way or Two-way, then copy the plan. A revert alone is
     two-way. A migration, deleted data, or a changed public contract is
     one-way. -->

Two-way. Revert the commit. No data, schema, or public contract changes.


## Deployment
<!-- What must happen for this to run: new environment variables, commands to
     run such as a migration or a package install, and their order. "None."
     when nothing is needed. -->

None.


## After merge
<!-- summary:optional
     What to do once the PR is merged, when the change goes out behind a flag
     or a staged rollout: the step that turns the flag on, the number to watch,
     the sign that means roll back, and the rollback steps, copied from
     plan.md's Rollout when it has one, else its Rollback and Risks, and from
     the Rollout review in review.md.
     Leave it empty when the change needs no follow-up after the merge. Baozi
     turns no flag on and rolls nothing back; this tells the people who do.
     /baozi-open-pr copies it under the Deployment heading of the PR.
     An older summary.md without this section still passes summary-check.sh. -->

None.


## Open items
<!-- Every open item the handover step of /baozi-build found, one line each,
     in the shape
     `- Danger: <item>` for something that can break after the merge, or
     `- Test Result: <item>` for something not tested or not verified.
     "None." when there are none. summary-check.sh refuses any other shape. -->

- Danger: no page links to a dish today. A later link to a dish already in the cache may leave the tab reading "baozi-food" under a shown dish (review 🟢, `page.tsx:56`), so the task that adds the link checks the title again in a browser
- Danger: `next` 16.4.4, pinned before this task, has a moderate security advisory that `npm audit` reports. Upgrading it is a separate task
- Test Result: the live check is recorded as skipped, because the project has no `verify-` skill. The browser drives of the implement step are outside it
- Test Result: the plan's Forward step could not run as written, since Forward is disabled after "Back to home". The browser Back button was used to return to the dish
- Test Result: what a screen reader speaks on Back or Forward to a dish was not verified


## Cost
<!-- summary:optional
     What `baozi task-cost . <task>` prints, unchanged: the sessions, turns,
     and active time of the task, and its tokens by model, the subagents apart.
     "Not recorded." when it exits 1. It stays out of the PR body.
     An older summary.md without this section still passes summary-check.sh. -->

Sessions 3 · Turns 6 · Active time 22m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 50 | 162,823 | 1,690,829 | 25,116 |
| `claude-sonnet-5-6` | 84 | 132,456 | 3,455,913 | 27,137 |
| `claude-opus-5-6`, subagents | 44 | 140,905 | 924,597 | 27,131 |
| `claude-sonnet-5-6`, subagents | 28 | 83,350 | 682,307 | 9,295 |
| Total | 206 | 519,534 | 6,753,646 | 88,679 |


## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
