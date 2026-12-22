# Summary of untrack-next-env

> [!NOTE] Draft
> Created `2026-12-22` · Updated `2026-12-22` · Kind `quick` · Risk `low`

## What changed

`next build` rewrites the tracked file `apps/frontend/next-env.d.ts` on every check, so git must stop tracking it and the stray copy must go.

- `.gitignore`: ignores `apps/frontend/next-env.d.ts`.
- `apps/frontend/next-env.d.ts`: no longer tracked. `next build` writes it again on disk, and git ignores it.
- `wiki/tasks/2026-12-22-database-reachability-query/full-check.restored/`: deleted. It held one copy of the same file, committed in `03ef63e`.
- `tests/test_ci_workflow.py`: a new test checks that git tracks no `next-env.d.ts` and ignores the one of the frontend. CI already runs this file.

## Test

- `python3 tests/test_ci_workflow.py`: `test_git_ignores_next_env_and_tracks_no_copy` failed before the change, because git tracked both files. After it, 5 passed.
- Full suite, `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`: 152 backend and 39 frontend tests passed.
- `docker compose exec -T frontend npx tsc --noEmit` passed with `next-env.d.ts` missing from disk.
- `docker compose exec -T frontend npm run build` passed and wrote the file again, and `git status` listed it as ignored.

Not tested: a CI run, and a start of the frontend container from a fresh clone.

## Review

`baozi-code-reviewer`: no findings on the lines of this diff. The reviewer could not run the tests; the session that wrote the change ran them.

## Commit

`chore: stop tracking the generated next-env.d.ts`, on `chore/untrack-next-env`. The base branch is `dev`.

## Related

- [The lesson that recorded the rewrite](../2026-12-22-database-status-footer/lesson-learned.md)
