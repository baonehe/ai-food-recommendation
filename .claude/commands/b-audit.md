---
name: b-audit
description: Grade baoOS against its case coverage catalog, on paper or in a scratch run, and score the result
argument-hint: "[paper|run] [--out <dir>]"
---

# `/b-audit [paper|run] [--out <dir>]`

Hands the audit to the `bao-auditor` agent, which grades baoOS against `.claude/skills/bao-case-audit/catalog.md` and scores the record. The pass defaults to `paper`, and the output folder to `.baoos-audit/`.

## Steps

1. Read the pass and `--out`. Anything other than `paper` or `run` as the pass is a usage error: show the usage line above and stop. An `--out` inside `.claude/` is refused the same way.
2. Dispatch the `bao-auditor` agent (Agent tool) with the pass, the output folder, and the record name `run-<date>-<pass>.md`, where `<date>` is today as `YYYY-MM-DD`. If that file already exists in the output folder, name it `run-<date>-<pass>-<n>.md` with the lowest `<n>` from 2 up that is free. A record is never overwritten.
3. Relay the agent's report without regrading it. If it stopped because the catalog is missing, say so and stop.
4. After a run pass, show the session cases the agent listed and tell the user to provoke each one in a real session, then write the grade and the evidence into the record and run `sh .claude/scripts/case-audit-score.sh --write <record>` again.

## Rules

- Never grade in the main session. The agent owns every read, provocation, and write the audit makes.
- Never write inside `.claude/`.
- Never provoke a case in the real project. A run pass works only in a scratch copy.
- Never edit a number in the score block by hand. Rerun the script.

## Output shape

    Record: .baoos-audit/run-2026-10-06-paper.md

    | Coverage | 87 / 124 = 70.2% | not measured |
    | Core cases below 2 | A1, B3, C4, E2, E6, F1 | none |
    | Below 2, open | 29: A1, A3, ... | none |

    Verdict: pending: 12 core cases not measured
