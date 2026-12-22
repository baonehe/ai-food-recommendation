# Lesson learned from database-status-footer

> [!QUOTE] Recorded
> Created `2026-12-22` · Updated `2026-12-22`

<!-- `baozi task-advance` writes the status line from state.yml. This artifact
     ends the task and is not revisited. Set Updated only if you come back and
     correct it. -->

> [!SUMMARY]
> Polling at a fixed rate needs the time the last check took. The review found no blocking issue, and one test ran the wrong path without failing. The spec still lacks AC11 and AC12, and nobody has driven the footer in a real browser.

## What I did not know at the start

- TanStack Query counts `refetchInterval` from the result, not from the start of a check. With a plain `60_000`, checks of 8 to 10 seconds start about 70 seconds apart and AC9 fails (`plan.md`, Recommendation).
- A test can pass on the wrong path. `resolve(answer(true))` gave `fetch` a function instead of a response, so the held-check and clock-set-back tests ran the `NETWORK_ERROR` path. They asserted only when the next check started, so nothing failed (`review.md`, 🟡, fixed in round 1).
- `tsc` accepts that mistake because `new Promise((resolve) => ...)` with no type argument takes any value. On a scratch copy, `new Promise<StubResponse>(...)` rejected the same line with TS2345.
- The requirement added AC11 and AC12, which the spec never received. `baozi spec-gate . health-status --approved` fails on both, so the spec cannot be marked Built.
- `next build` rewrites the import paths of `apps/frontend/next-env.d.ts`, which git tracks. The full check restores the file and leaves a copy in `full-check.restored/`. The copy of SL1 was committed in `03ef63e`.

## What I would do differently

- Add a criterion that appears while the requirement is agreed to the spec in the same step, with its id in the Covers cell of the slice, and run `baozi spec-gate . <spec> --approved` before planning.
- Give each `fetch` stub a typed response, and assert the text on screen before asserting the timing.
- Set up a way to drive a browser before a plan names a live drive as proof. The plan named one for AC6 to AC9 and AC11, and the project had no `verify-` skill.
- Drive the hidden-tab return, a stopped database, and a stopped backend in a real browser before the merge. The live check covered only the API and the server-rendered HTML, as `summary.md` says.

## The technique this task used
<!-- Name it. A technique with no name cannot be looked up or reused. -->

Fixed-rate polling with a clamped delay: the next wait is the cycle minus the time the last check took, held between 1 and 60 seconds. `untilNextCheck` in `apps/frontend/src/app/database-status-footer.tsx` gives that one value to both `refetchInterval` and `staleTime`, so a return to a hidden tab checks at once only when a check is due.

It was chosen after a spike against the installed library: a throwaway script measured the gaps between starts on query-core 5.105.3 before the plan was approved.

## Findings by domain
<!-- Copy the Markdown table review-counts.sh prints, one row per reviewed
     domain with its count of 🔴, false positives left out. Use no hard tabs.
     A domain with 0 is recorded deliberately. It is evidence the
     domain was reviewed and came back clean. -->
<!-- growth:begin -->
| Domain | Blocking |
| --- | --- |
| code-review | 0 |
| spec | 0 |
| standards | 0 |
<!-- growth:end -->

## Navigation signals
<!-- Copy the lines signal-recurrence.sh --markdown prints,
     unchanged, or write None. A later /baozi-learn counts a signal as
     recurring by matching these lines exactly. -->

- `repeated-call · Bash · cat /home/baotdg/source/workspace/workspace-orchesration/plugins/baozi/rules/components.md /home/baotdg/source/workspace/workspace-orchesration/plugins/baozi/rules/markdown.md /hom`
- `repeated-call · Bash · orca-ide orchestration check --terminal term_d8a806b0-4121-407a-8684-21bbd81c991a`
- `repeated-read · <external>/asking.md`
- `repeated-read · <external>/axes.md`
- `repeated-read · <external>/components.md`
- `repeated-read · <external>/explore-handoff.md`
- `repeated-read · <external>/markdown.md`
- `repeated-read · <external>/plan-fields.md`
- `repeated-read · <external>/review-format.md`
- `repeated-read · <external>/review-sources.md`
- `repeated-read · <external>/targets.md`
- `repeated-read · <external>/writing.md`
- `repeated-read · apps/backend/app/services/database_status.py`
- `repeated-read · apps/frontend/src/app/database-status-footer.test.tsx`
- `repeated-read · apps/frontend/src/app/database-status-footer.tsx`
- `repeated-read · apps/frontend/src/app/layout.tsx`
- `repeated-read · apps/frontend/src/app/page.test.tsx`
- `repeated-read · apps/frontend/src/app/page.tsx`
- `repeated-read · apps/frontend/src/app/providers.tsx`
- `repeated-read · apps/frontend/src/lib/graphql-client.ts`
- `repeated-read · docs/architecture/frontend.md`
- `repeated-read · wiki/ARCHITECTURE.md`
- `repeated-read · wiki/CONVENTIONS.md`
- `repeated-read · wiki/TESTING.md`
- `repeated-read · wiki/decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md`
- `repeated-read · wiki/operations/commands.md`
- `repeated-read · wiki/specs/health-status.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/plan.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/requirement.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/review.md`

## Outcome after merge
<!-- Only when summary.md has an After merge section with content, and the
     summary is Merged. One of: turned on for everyone, the flag was removed,
     or rolled back, with the date and what was seen. /baozi-learn asks once.
     When the flag is on for everyone, add the follow-up task that removes it. -->

Not applicable yet. Both slices are merged into `dev` and neither is on `main`, so `ship.status` is still `draft` and nothing has reached production.

## Reusable standard?
<!-- If yes, the /baozi-wiki command that would record it. -->

Yes, two:

- `/baozi-wiki testing`: a `fetch` stub has a typed response, and a timing test first asserts the text on screen
- `/baozi-wiki architecture`: the `widgets` row lists `database-status`, deferred in `summary.md`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
- [health-status spec](../../specs/health-status.md)
