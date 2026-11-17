# Changelog

Each section names a change a project notices after an upgrade, newest first. `upgrade.sh` prints every section the project's installed copy of this file lacks.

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
