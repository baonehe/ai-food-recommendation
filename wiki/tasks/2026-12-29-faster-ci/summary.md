# Summary of faster-ci

> [!NOTE] Draft
> Created `2026-12-29` · Updated `2026-12-29` · Kind `experiment` · Risk `low`

> [!SUMMARY]
> The `ci` job takes 93.9 s in the local replay, down from 232.6 s, and it still runs every check. Five changes were kept and one was reverted. The first run on GitHub has to confirm the gain.

## Question

Which changes make the `ci` job of `.github/workflows/ci.yml` finish sooner, while it still runs every check it runs today and the dev setup stays as it is? The user named no target.

The last three successful runs on `dev`, read with `gh run view`, show where the time goes:

| Step | Run 52475237532 | Run 51710201657 | Run 51657976364 |
| --- | --- | --- | --- |
| Start | 88 s | 64 s | 79 s |
| Lint and types | 15 s | 9 s | 12 s |
| Tests | 140 s | 126 s | 135 s |
| Build | 8 s | 5 s | 7 s |
| Codegen drift | 2 s | 1 s | 1 s |

## Measurement

Command: `python3 /tmp/faster-ci-bench/bench.py <label> --runs 3`

Baseline: `232.6 s` · 3 runs, spread 228.9 s to 238.9 s

Result: `93.9 s` · 3 runs, spread 93.3 s to 96.1 s

The script stays outside the repository. It clones the working tree, reads the steps from `ci.yml`, and runs them with the machine's Docker under the Compose project `faster-ci-bench`. All containers share CPUs 0 to 3, since the hosted runner has 4 CPUs. Memory has no limit. Each run starts with new volumes, so the Python and npm packages are downloaded again, and ends by removing that project's containers and volumes.

The baseline step times match the GitHub runs above. Start took 77.7 s and Tests took 138.4 s.

## Attempts

| # | Change | Before | After | Verdict |
| --- | --- | --- | --- | --- |
| 1 | Shorten the 8 s check deadline to 2 s in nine tests that wait it out | 232.6 s | 197.1 s | kept, 197.0 s to 198.2 s |
| 2 | Turn off `npm audit` during `npm ci` in CI | 197.1 s | 138.5 s | kept, 134.0 s to 153.4 s |
| 3 | Migrate one database per pytest session and copy it for each test | 130.7 s | 118.4 s | kept, 115.6 s to 125.8 s |
| 4 | Run the test suites in the background during lint, build, and codegen | 118.4 s | 105.8 s | kept, 101.6 s to 107.4 s |
| 5 | Check container health every second during startup in CI | 105.8 s | 95.5 s | kept, 95.4 s to 96.5 s |
| 6 | Turn off `fsync` in the CI Postgres | 95.5 s | 96.2 s | reverted, no gain, 94.2 s to 132.9 s |

### Attempt 1

`conftest.py` sets the short deadline for the nine tests of `test_database_reachable.py` that wait the deadline out. Every other test keeps 8 s. `test_a_check_that_waits_out_its_time_adds_one` still waits out the real 8 s.

An earlier set gave a median of 225.2 s, from 193.6 s to 294.2 s, while other work raised the machine's load average to 16.6. That set is not used. Every later run started only below a load average of 6.5, because the baseline runs started between 3.2 and 6.3.

### Attempt 2

`npm ci` took 72 s with the audit and 20 s to 26 s without it. One install in attempt 6 stalled for over a minute with the audit off, so both settings were measured again, one straight after the other. The median was 128.0 s with the audit on, from 113.3 s to 130.4 s, and 102.1 s with it off, from 98.1 s to 103.0 s.

The audit only printed a warning in the container's log. It never failed the job.

### Attempt 3

The first set gave 119.7 s against the 138.5 s of attempt 2. That difference of 18.8 s was smaller than the 19.4 s spread of attempt 2, so both states were measured again as a pair. The table shows the pair. Before ranged from 127.0 s to 132.1 s.

### Ideas not tried

- A 1 s deadline in the tests would save about 9 s more, but `test_app_meta_answers_while_checks_hang` would then have half a second to finish.
- Starting pytest once the backend is healthy, before the frontend is, may help on GitHub. Locally the backend is healthy last, so this command cannot show a gain.
- An `actions/cache` for npm and uv packages cannot be measured locally.

## What local runs cannot show

- The time on GitHub. Read the step times of the pull request's first run and compare them with the table under **Question**.
- The image pull, which took about 7 s in run 52475237532. The images were already on this machine.
- The effect of GitHub's network on `npm ci` and `uv sync`. The backend was healthy 11 s after its start on GitHub, and about 30 s after it here.
- Whether the runner's Docker Engine supports `start_interval`, which needs version 25 or later.
- Timing-sensitive tests on the hosted runner, now that lint and build run beside the start of pytest.

## Review

All 304 backend tests and 80 frontend tests passed in each of the three final runs, with lint, types, build, and codegen. `baozi test-run` did not run, because the dev containers were stopped.

`baozi-code-reviewer` returned no 🔴, one 🟡, and two 🟢 findings:

| Finding | Outcome |
| --- | --- |
| 🟡 The hang tests still allowed 10 s, so a check could overrun a 2 s deadline by 8 s | Fixed in `conftest.py` |
| 🟢 Tests that expect `true` also got the 2 s deadline | Fixed, they have 8 s again |
| 🟢 `tests/test_ci_workflow.py` does not pin the final `Tests` step | Open, the file is outside the agreed scope |

The fix requires each request of those nine tests to finish within 4 s, the 2 s of slack the tests had before. With a deliberate second wait added to the check, all nine failed. The reviewer did not read the fix.

With a deliberately broken fixture, the background tests turned the `Tests` step red with exit code 1.

## Rollback

Two-way. Revert the commit. It changes no product code, no data, and no migration.

## Merge danger

The `ci` check guards `main`. Its test result now depends on the last step, which reads the exit code the background tests wrote. If a later edit drops that step, the job turns green with failing tests, and `tests/test_ci_workflow.py` does not notice.

`docker-compose.ci.yml` applies only where `COMPOSE_FILE` names it, so `docker compose up` on a developer's machine does not change.

## Handover checklist

- [x] Acceptance criteria: an experiment has none
- [x] Lint, type check, tests, build: all passed in the three final runs
- [x] Architecture, design system, API contract: no open 🔴 finding
- [x] Tests for new behavior: no product behavior changed, and a deliberate overrun fails nine tests
- [x] Secrets: the diff holds no `.env` file and no key
- [x] Documentation: no page describes the changed steps

## Commit

`ci: shorten the CI job by cutting idle waits`, on `experiment/faster-ci`.

## Related

- [Commands](../../operations/commands.md)
- [Testing](../../TESTING.md)
