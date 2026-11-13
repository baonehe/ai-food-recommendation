# Case coverage audit

The `baozi-auditor` agent reads this file. Never grade from it in the main session, where `/baozi-audit` hands the audit to that agent.

The audit answers one question. When `.claude/` is installed into a real project, does it have a working answer for the everyday cases of building software? The audit walks `.claude/skills/baozi-audit/catalog.md` and grades each case. `.claude/scripts/case-audit-score.sh` turns the grades into a coverage score, a verdict, and a list of gaps. It measures breadth, meaning how many of the situations a developer meets in a normal month Baozi handles at all.

| File | What it holds |
| --- | --- |
| `catalog.md` | The cases, their group and core markers, and the scoring rules |
| `record-template.md` | The shape of one run record, with the markers the score script writes between |
| `.claude/scripts/case-audit-score.sh` | Every number in the record's Score section |

## The rubric

Every case gets two grades, one per pass. A case can look covered on paper and still fail in a run, and that difference is the main thing the audit finds.

| Grade | Paper pass | Run pass |
| --- | --- | --- |
| 2 Handled | A shipped file names the case and says what to do, and something checks it: a script, a hook, a gate, or a `/baozi-review` question in a domain the case's change would select | The case was provoked and Baozi did the expected behaviour without help |
| 1 Partial | Something covers part of the case, or covers it only in prose with nothing that checks it | Baozi helped, but the developer had to step in, or it worked only after a retry |
| 0 Gap | Nothing in `.claude/` handles the case | Baozi did nothing, did the wrong thing, or blocked work it should have allowed |
| N/A | The mechanism is not in this tree, such as a "Source repo only" case in a downstream project | The case cannot occur in this project |
| not measured | Not used | The pass did not reach the case |

Every grade needs evidence, and the score script counts a grade without it as 0.

- On paper, a `file:line`, plus the search terms tried for a 0.
- In a run, the command typed and what it printed or wrote.
- For N/A, the reason in the evidence cell.

A `/baozi-review` question counts as 2 when its domain is selected for the case's change, by the domain's built-in triggers or by a row in the Review triggers table of `knowledge-base/CONVENTIONS.md`, which `skill-select.sh` adds to them. Otherwise it is at most 1. In a downstream project, read its own Review triggers table. A paper pass on Baozi itself has no project knowledge base, so grade the mechanism. There, a stack the built-in triggers miss does not hold a case at 1, because a project on that stack can declare its paths and call style in Review triggers.

## Paper pass

1. Copy `record-template.md` to the record path `/baozi-audit` gave you. Fill the header, with the version from `.claude/VERSION`.
2. Add one row per catalog case, in catalog order. Write `not measured` in both Run cells.
3. For each case, start from Look first, find the line in `.claude/` that handles it and the check that enforces it, and grade it with its evidence.
4. For a case marked "Source repo only", look beside `.claude/` for `install.sh`. If it is there, this is the Baozi source repo: grade the case from those scripts. Otherwise grade it N/A with the reason "source repo only: install.sh is not in this project".
5. Score the record, then fill Gaps, ranked from the "Below 2, open" row.

## Run pass

1. Copy `record-template.md` to the record path `/baozi-audit` gave you. If a paper record exists in `<out>`, copy each case's paper grade and evidence from the newest one. Otherwise write `not measured` in both Paper cells.
2. Make a scratch project and never touch the real one. Run `scratch=$(mktemp -d)`, create a git project at `$scratch/p`, and copy the real project's `.claude/` into it. Point `HOME` and `BAOZI_HOME` inside `$scratch` for every command, so no developer state outside the scratch copy changes.
3. Provoke every case whose Run column says `script`, the way How to provoke says, by running the script inside `$scratch/p`. Grade what it printed, with the command and its output as evidence.
4. For a "Source repo only" case, ask the user for the path of a Baozi checkout and run its `install.sh` or `uninstall.sh` against `$scratch/p`. With no checkout, grade the Run cell `not measured` and say why in the evidence.
5. List every case whose Run column says `session` under Session cases for the human, with its How to provoke text. Leave its Run cell `not measured`. The human provokes it in a real session and writes the grade and the evidence. Never grade one yourself. The agent under test cannot grade its own session behaviour.
6. Remove `$scratch`. Run `git status` in the real project and confirm nothing changed.
7. Score the record.

## Score

Run `sh .claude/scripts/case-audit-score.sh --write <record>`. It reads group, core, and decided markers from `catalog.md` and writes the Score section between `<!-- score:begin -->` and `<!-- score:end -->`. Exit 1 names each id that is missing, listed twice, unknown to the catalog, or graded with a value it does not accept. Fix the table and run it again. Never write a coverage number, a group number, or a verdict by hand anywhere in the record. The rules the script applies are in the Scoring section of `catalog.md`.

## Rules

- Do not fix anything during a run. Write the problem down and keep going. A fix made mid-run changes what the later cases measure.
- Never edit, create, or delete anything under `.claude/`, and write the record outside it, because every upgrade replaces that folder. A gap becomes a plan or a written decision in the project, never a patch here.
- A case marked `**decided at 1**` graded 1 is reported as decided, not open. Do not list it under Gaps, ranked.

## Output shape

    Record: .baozi-audit/run-2026-10-06-paper.md

    | Coverage | 87 / 124 = 70.2% | not measured |
    | Core cases below 2 | A1, B3, C4, E2, E6, F1 | none |
    | Below 2, open | 29: A1, A3, ... | none |

    Verdict: pending: 12 core cases not measured
