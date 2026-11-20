# Changelog

Each section names a change a project notices after an upgrade, newest first. `upgrade.sh` prints every section the project's installed copy of this file lacks.

## 2026-11-19: a fresh reader paraphrases the requirement

- Before the last interview round, `/baozi-task` starts one fresh subagent that reads only the drafted requirement and returns what it asks for, what exists today per the draft, and what it could not tell. The round shows that paraphrase below the draft, and the draft is rewritten once where the paraphrase misread it. The bare `yes` still approves the requirement, so no stop is added.
- A task run by `baozi-conductor`, which has no Agent tool, skips the paraphrase and says so.

## 2026-11-19: every template ends with a Related section

- Every template except the guard file ends with a Related section, holding `None` until a writer links a page. `rules/markdown.md` says a page with nothing related writes `None` there.
- `summary-check.sh` now fails a `summary.md` with no Related section, because it checks every heading of the template.
- `/baozi-setup-knowledgebase` may list existing knowledge-base pages as missing the Related section and offer to add it.

## 2026-11-19: a review page that says whether to merge

- The review page opens with a verdict, then what the change does, its techniques, the business flow before and after, how far to trust the review, trade-offs, the developer's decisions, open findings, the files changed, and what to learn. It no longer prints the diff.
- `baozi-reviewer` writes `review-brief.md` beside `review.md` in each round, from the new template. The page renders its mermaid fences as drawings when the `agentic-mermaid` CLI is installed and as code when it is not. `review.md` keeps its format.
- The verdict turns to out of date when a file changed after the last round, and names the commits since.
- The trust section reads `test-report.md` for the run and how many acceptance criteria have a passing test, and the files table marks each file inside or outside the plan's scope.
- A finding's text no longer ends in its raised round, and the Standards axis `Comments:` line is no longer listed as a missing standard.
- `agentic-mermaid-render.sh` drops the `architectural-plan` look, which upper-cased every label, and renders with the CLI's strict security policy.

## 2026-11-19: subagents pass run_in_background false

- `/baozi-review` step 6 and the simplify step of `/baozi-implement` pass `run_in_background: false` on each Agent call. A call that left the parameter out started its subagent as a background task under `claude -p`, so a source could still be running when its caller returned.

## 2026-11-18: a light review for an isolated change

- `/baozi-review` first runs `review-sources.sh`, which picks a `light` or `wide` review. A change to an API route or a data model, a plan whose rollback goes through a flag, a migration, or a staged release, a plan with a Rollout section or no rollback, or a diff with no base gets a `wide` review with all four sources through `baozi-reviewer`, as before.
- Every other change gets a `light` review: `/code-review`, plus `security-review` when `risk-areas.sh` reports `security`, `spec` when `requirement.md` has acceptance criteria, and `standards` when a standards page is recorded. The session runs it without `baozi-reviewer` and writes `session` as the Reviewer, unless it wrote the task's code.

## 2026-11-18: a cheaper review

- `/baozi-review` sends a 🔴 to a verifier only when one source raised it alone. Findings that name the same file, overlapping lines, and the same claim merge into one marked `· also raised by <domains>`, and that 🔴 stays without a verifier.
- The skill holds the whole `review.md` format, so `baozi-reviewer` no longer reads `review-parse.awk`, `review-gate.sh`, `task-doc.sh`, or the review template to learn it. Outside Orca, `/baozi-review` starts the reviewer through the Agent tool without reading `role-tab.md` or `orca-tabs.yml`.
- `/baozi-review` ends at the review. With an open 🔴 it ends with `→ Next: /baozi-fix-review` and no longer runs `/baozi-fix-review`, `/baozi-test`, and a new review itself. A `baozi-conductor` flow still sends the repair to the coder.

## 2026-11-18: review waits for its sources

- The reviewer starts its four review sources in the foreground, all in one message. Started in the background, a source could report after the reviewer had returned, and the review ended with no `review.md`.
- `/baozi-implement` starts its `/simplify` subagent in the foreground for the same reason, so a coder subagent no longer returns before the skipped fixes reach `progress.md`.

## 2026-11-16: review runs on the built-in commands

- `/baozi-review` starts four fresh subagents at once: the built-in `/code-review` at level `high`, the built-in `/security-review` in round 1 only, a Spec axis against `requirement.md` and `plan.md`, and a Standards axis against `CONVENTIONS.md`, `ARCHITECTURE.md`, and the comment rules. `review.md` names four domains: `code-review`, `security-review`, `spec`, and `standards`.
- `.claude/references/review-domains/` and `/baozi-review-panel` are gone.
- `/baozi-implement` ends with the built-in `/simplify` on the task's range, then checks the scope again.
- `sensitive-domains` takes only `security`, `api`, `data`, and `accessibility`. An old review domain such as `performance` is dropped with a warning. Remove it from the file to silence the warning.
- `growth-report.sh` counts an old domain name under its new one, so the growth ledger keeps its history.
- The review range starts at the task's start commit, so commits made before the task, such as a Baozi upgrade, are not reviewed.

## 2026-11-16: settings and defaults

- The per-file templates `flow.yml`, `quick.yml`, `plane.yml`, `pages.yml`, `backlog.yml`, and `orca-tabs.yml` are gone. `.claude/switches.yml` holds their keys, and a copy the project made of an old file is still read after it. `.claude/references/settings.md` lists every key with its default.
- `planner-decides` defaults to `yes`, so in a repair round the planner approves its own `plan.vN` unless the project sets `no`.
- `sensitive-domains` defaults to `security data`. A project that wants the quick lane to refuse API changes sets `security api data`.
- The `deny` rules for the autonomy and switches files now name `/.claude/autonomy.yml` and `/.claude/switches.yml`. The old rules matched a file at the project root. The upgrade renames each old rule in the list the project keeps it in.

## Related

- [Every setting](references/settings.md)
- [The upgrade script](scripts/upgrade.sh)
