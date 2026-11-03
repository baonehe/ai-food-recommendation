# Lesson learned from 2026-11-03-frontend-app-info

> [!QUOTE] Recorded
> Created `2026-11-03` · Updated `2026-11-03`

<!-- Status: Recorded once written. This artifact ends the task and is not
     revisited. Set Updated only if you come back and correct it. -->

## What I did not know at the start

- A tool that writes files into the project changes what the checks see. After the first `next dev`, `prettier --check .` failed 68 files under `.next/`, and Next rewrote `tsconfig.json`, which also broke `format:check`. I only found both by running the dev server and then the checks, because the plan listed 15 files and no ignore file.
- Next 16 serves no `<title>` unless `layout.tsx` exports `metadata`. Vitest with jsdom renders `Page` only, so no unit test could see it. A headless Chrome run found it, and `/b-test` marked the task Fail on a WCAG 2.2 level A criterion that `CONVENTIONS.md` already required.
- `FRONTEND_ORIGIN` has to follow `FRONTEND_PORT`. With the origin fixed at port 3000, changing the frontend port makes the backend's CORS refuse the page.
- A squash merge breaks a stacked branch. After pull request 1 was squash-merged, `ac5417c` was no longer an ancestor of `main`, so the branch needed `git rebase --onto origin/main ac5417c`. `scope-check.sh` then counted a file that came from `main` as this task's change, until `Started at` moved to `e23a1f6`.
- A reviewer can leak secrets without trying. The round 1 reviewer ran a read-only `docker compose config --environment` to check one value, and the command printed the whole shell environment, API tokens included.

## What I would do differently

- Run the dev server once, then `lint`, `format:check`, and `tsc --noEmit`, before the plan fixes its file list. The generated folder and the rewritten `tsconfig.json` would then have been in the plan, and I would not have changed `format:check` and `tsconfig.json` mid-build.
- Read the recorded standard against the page at plan time. `CONVENTIONS.md` says WCAG 2.2 AA, and a document title is one line of that standard. A title in the plan would have caught the defect at build, not at `/b-test`.
- Write a Discoveries entry in the same step that changes a fact a knowledge-base page records. `/b-implement` asks for it, and I skipped it. That entry is the one 🔴 finding of this review, so a skipped step cost a review round.
- When a plan says its base is the branch after another slice merges, wait for the merge, or plan the `rebase --onto` before the first commit. I started on the unmerged branch and had to move the base at publish time.
- Tell every reviewer, in its brief, not to run commands that print the environment.

## The technique this task used

Reproduce a reviewer's claim as a failing test before the fix. The adversarial review returned 11 claims. For the three I accepted, I wrote a test that failed with the exact error the reviewer predicted: a `TypeError` on a JSON `null` body, a `TypeError` on `appInfo: null`, and React's "Functions are not valid as a React child" for the code `constructor`. The other eight were classified and recorded without a test.

The second technique was a headless Chrome script as the red command for a defect no test could reach. `/tmp/check_title.py` exited 1 with `head_title_elements=0`, `layout.tsx` got the fix, and the same command exited 0. It sits at rung 4 of `.claude/references/debug-loops.md`.

## Findings by domain
<!-- The rows review-counts.sh prints, one per domain the review ran,
     tab-separated: <domain><TAB><count of 🔴>, false positives left out.
     A domain with 0 is recorded deliberately. It is evidence the
     domain was reviewed and came back clean. -->
<!-- growth:begin -->
accessibility 0
api 0
comments 0
convention 0
correctness 1
data 0
design 0
performance 0
requirement 0
security 0
<!-- growth:end -->

## Reusable standard?

Yes, for three pages. All are proposals, and the developer decides.

- `/b-knowledge conventions` to extend the heading "Which WCAG level the UI must meet, and what checks it". The existing text says "WCAG 2.2 AA. A manual keyboard pass over the critical flows before each release checks it. No automated tool runs, because the playbook adds no dependency before a need appears." The proposed addition is that a page's document title and language are checked in a real browser at `/b-test`, because no unit test sees them. The same page can also record that the `.next/` folder is excluded from `format:check`.
- `/b-knowledge testing` to record that a check on the served HTML document needs a browser-level test, and that Vitest with jsdom does not reach it. Once Playwright exists, a title check belongs there.
- `/b-knowledge operations` to record the frontend commands (`docker compose exec frontend npm test`, `npm run lint`, `npm run format:check`) and the start command with ports 3000 and 8000. `2026-11-03-operations-commands` covers it.

The two stale-page entries from this task's Discoveries stay with those commands: `CONVENTIONS.md:7` and `ARCHITECTURE.md:23`.
