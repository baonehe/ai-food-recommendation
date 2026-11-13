---
name: baozi-audit
description: Grade Baozi against its case coverage catalog, on paper or in a scratch run, and score the result
argument-hint: "[paper|run] [--out <dir>]"
---

# `/baozi-audit [paper|run] [--out <dir>]`

Hands the audit to the `baozi-auditor` agent, which grades Baozi against `.claude/skills/baozi-audit/catalog.md` and scores the record. The pass defaults to `paper`, and the output folder to `.baozi-audit/`.

The agent reads the files below. This session reads none of them.

| File | What it holds |
| --- | --- |
| `rubric.md` | The grades, the procedure for each pass, the rules every pass follows, and the output shape |
| `catalog.md` | The cases, their group and core markers, and the scoring rules |
| `record-template.md` | The shape of one run record, with the markers the score script writes between |

## Steps

1. Read the pass and `--out`. A pass other than `paper` or `run` is a usage error. Show the usage line above and stop. An `--out` inside `.claude/` is refused the same way.
2. Dispatch the `baozi-auditor` agent (Agent tool) with the pass, the output folder, and the record name `run-<date>-<pass>.md`, where `<date>` is today as `YYYY-MM-DD`. If that file already exists in the output folder, name it `run-<date>-<pass>-<n>.md` with the lowest `<n>` from 2 up that is free. A record is never overwritten.
3. Relay the agent's report without regrading it. If it stopped because the catalog is missing, say so and stop.
4. After a run pass, show the session cases the agent listed and tell the user to provoke each one in a real session, then write the grade and the evidence into the record and run `sh .claude/scripts/case-audit-score.sh --write <record>` again.

## Rules

- Never grade in the main session. The agent owns every read, provocation, and write the audit makes.
- The rubric, the rules every pass follows, and the output shape are in `.claude/skills/baozi-audit/rubric.md`, under The rubric, Rules, and Output shape.
