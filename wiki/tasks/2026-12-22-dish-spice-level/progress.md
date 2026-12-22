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

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

- Fix round 1: Strawberry's `MaxAliasesLimiter`, in `app/graphql/schema.py`, was dropped because it follows every fragment spread again, so a small request blocked the event loop.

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

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

- The open 🔴 in `review.md` at `app/graphql/schema.py:161`, `MaxIntrospectionDepthRule`: present on base `67416b6`. Fix it by its own bug task in another worktree, merge into `dev`, bring it into this branch, then review again. Answer to Q3 came as Orca message `msg_ec2bf5f503f5` from the conductor tab, not typed in this tab.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
