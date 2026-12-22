# Progress on dish-spice-level

> [!SUCCESS] Complete
> Created `2026-12-22` · Updated `2026-12-23` · Started at `67416b6b87adb780c83b4b033749303cf5cebd17`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Schema: `dishes` requires a spice level from 0 to 3
- [x] 2. Backfill: every stored dish gets the level of the matching rule, or nothing changes
- [x] 3. Import file: `do_cay` is required and holds a whole number from 0 to 3
- [x] 4. Import write: the stored level is the level of the last import that committed
- [x] 5. API: `dish` returns one dish with its level
- [x] 6. Documents describe the stored level and the public field

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- Fix round 1: added `MaxAliasesLimiter` with a limit of 100 for the whole schema. The answer to fix it came as an Orca message from the conductor tab `term_a95c13bd-d58b-40f7-bf3a-369ad90bdca9`, not typed in this tab. Undo by removing the extension, its two tests, and the sentence in `docs/technical-design.md`.

- Fix round 2: replaced it with `AliasLimit`, which counts each aliased field written in the document once. The limit stays 100. An alias inside a fragment spread twice counts once.

- Fix round 4: the user chose on 2026-12-23 to run the alias limit before the other rules and to limit the fields of a request, and approved one more round. `RequestLimit` replaces `AliasLimit`, and `RequestLimitFirst` runs it alone before validation. The limit of 100 fields was decided without asking. A conflicting request of 100 fields takes 0.24 s with logging on, 200 fields 1.6 s, and the largest standard introspection query has 72 fields. An alias always sits on a field, so 100 fields is now the limit that decides, and the alias limit only names the cause. At most 99 aliased `dish` reads fit in one request, when they share one fragment for their fields. Undo by raising `MAX_FIELDS` in `app/graphql/schema.py` and the number in the two documents.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

- Fix round 1: Strawberry's `MaxAliasesLimiter`, in `app/graphql/schema.py`, was dropped because it follows every fragment spread again, so a small request blocked the event loop.
- Fix round 4: a limit of 100 aliases and 100 fields, run before the other rules, closes the requests of review round 4 but not the whole problem. 98 fields inside 99 nested `... { }`, 2.4 KB, still took 22 s, because graphql-core compares the fields again at every level. Lowering `MAX_FIELD_COMPARISONS` to 5,000 cuts that to 0.45 s, but with `max_tokens` at 1,000 as well, 334 unknown fragment spreads in 2.8 KB still took 2 s, and a conflict after 62,400 line breaks, 64 KB, took 47 s, mostly in the error log. An agent measured this in process and tried requests that fit three more limits: fields, spreads, and inline fragments counted together, about 4,000 characters per query, and a shortened log message. The worst of them took 0.38 s.

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify skipped, invalid id tests also against a reachable database: the plan asks for both.
- simplify skipped, a template database for tests: new test infrastructure with no measured gain.
- simplify skipped, mapping `OperationalError` in `CodedErrors`: changes every resolver and its logging.
- simplify skipped, one factory for `spice_level_of` and `price_of`: two uses with different messages.
- simplify skipped, moving the Dockerfile `CMD` test: the plan ties AC3 to its file.
- simplify skipped, seeding through the importer: direct SQL keeps the seed independent of the code under test.
- simplify skipped, moving `UNREACHABLE_URL` and `client` to `conftest`: older tests outside the scope share the pattern.
- simplify also changed `appInfo` and `appMeta` in `schema.py`, which now share `read_database()` with `dish`. Codes and messages are unchanged.
- `mypy app tests` reports 15 errors under `tests/`, as the simplify agent counted. The project's check runs `mypy app` only.
- Validation of a small request can still block the event loop, on `dev` as well. The user chose on 2026-12-23 to close the whole class in a separate bug task, before `dev` is released to `main`. **Tried and failed** holds the numbers and the limits that were measured.

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

None. The 🔴 on `MaxIntrospectionDepthRule` was fixed on `dev` by PR #32, which the merge `c55b599` brought into this branch.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
