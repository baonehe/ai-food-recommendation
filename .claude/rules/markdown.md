---
paths: "**/*.md"
---

# Markdown rules

Created: 2026-08-13 · Updated: 2026-11-19

## Principles

- Structure first, style second
- Classify FACT / DERIVED / DECISION
- One fact → one owner → many projections
- Important first, maintenance last
- One clear idea per unit
- Consistency ≠ uniformity
- Picture before table when shape matters
- Name and reuse repeating components
- Select → normalise → adopt external sources
- Keep the principle set small

## The three kinds, three different laws

| Kind | What it is | Law |
| --- | --- | --- |
| FACT | Evidenced by source or data | Exactly one owner; everywhere else is a projection |
| DERIVED | Computed from facts | **Never hand-written**; reproducible at any time |
| DECISION | A person chose it; it does not follow from the facts | **Never auto-generated**; survives regeneration untouched |

## Document types

Pick the type from what the reader must be able to do once they have read the page. One page has one type.

| Type | Use when the reader needs to | Page shape, in order | Template |
| --- | --- | --- | --- |
| Overview | find their way around | One sentence on what this is, then links | none |
| How-to | finish one task | Goal, prerequisites, steps with results, check, failures | `${CLAUDE_PLUGIN_ROOT}/templates/docs/how-to.md` |
| Reference | look up an exact value | One sentence, then tables. No steps, no advice | `${CLAUDE_PLUGIN_ROOT}/templates/docs/reference.md` |
| Flow | understand a runtime path | Summary, diagram, step table, failure paths | `${CLAUDE_PLUGIN_ROOT}/templates/docs/flow.md` |
| Report | decide from what was found | Verdict, findings table, evidence per finding, method last | `${CLAUDE_PLUGIN_ROOT}/templates/docs/report.md` |
| Estimate | agree to scope and effort | Total, breakdown, assumptions, out of scope, risks | `${CLAUDE_PLUGIN_ROOT}/templates/docs/estimate.md` |
| Decision | know why something was chosen | Context, decision, rejected options | `${CLAUDE_PLUGIN_ROOT}/templates/repeating-entry/decision.md` |
| Specification | build to a requirement | Input, behavior, output | `${CLAUDE_PLUGIN_ROOT}/templates/task-lifecycle/requirement.md` |

## Page layout

1. One document, one type. Content of two types becomes two files that link to each other.
2. What the reader needs most goes first. A report leads with its verdict, an estimate with its total.
3. No dead ends. Every page except a `README.md`, an `index.md`, or a guard file ends with `## Related`. A page with no related page writes None under it.

### Checked by layout-check.sh

`baozi layout-check <file.md>` reports the findings below. It reads each limit from this table on every run.

It is not a hook. A finding is a prompt to look again, and a reference table may keep a long cell for a reason. The limits sit near the 95th percentile of 290 Markdown files measured on 2026-10-14, so they flag outliers.

| Id | Finding | Limit |
| --- | --- | --- |
| L1 | Table cell longer than this many characters | 100 |
| L2 | Paragraph or list item longer than this many words | 60 |
| L3 | Paragraph or list item with more inline code spans than this | 4 |
| L4 | More callouts on one page than this, not counting Document Status, Risk, or Decision Required | 3 |
| L5 | Page longer than this many lines with no `[!SUMMARY]` before its first H2 | 80 |
| L6 | Heading that skips a level, or sits at H5 or deeper | none |
| L7 | Page with no `## Related` section, other than a `README.md` or `index.md` | none |
| L8 | Line break in the middle of a sentence | none |

## AI writing

- Analyze fully before writing
- Remove noise, not necessary context
- Preserve decision-critical information
- Keep human-facing docs concise
- Put detailed analysis in working/research docs
- Project conclusions into final docs

## Review

- Is the owner of each fact clear?
- Is the right document type used?
- Is important information first?
- Does the document preserve necessary context?
- Is anything duplicated?
- Is maintenance guidance at the bottom?
