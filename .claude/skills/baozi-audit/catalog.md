# Case coverage catalog

> [!NOTE] Draft

Created: 2026-10-06 · Updated: 2026-11-05

> [!SUMMARY]
> The fixed list of everyday development cases that `/baozi-audit` grades Baozi against. Each row names the case, the behaviour Baozi should show, where to look first on paper, and how to provoke it in a run. The rubric and the procedure live in `.claude/skills/baozi-audit/rubric.md`. `.claude/scripts/case-audit-score.sh` reads group and core membership from this file.

## How to read a row

Case ids are stable. A removed case leaves a gap in the numbering; never renumber.

The first cell of a row holds the id, then either marker below, or both. The score script reads them, so keep their spelling.

| Marker | Meaning |
| --- | --- |
| `**core**` | The case must reach grade 2 in the run pass, or the verdict is Not effective whatever the coverage |
| `**decided at 1**` | The maintainer decided the case stays at 1, for the reason in its Expected behaviour cell. A grade of 1 is reported as decided, not as an open gap. A grade of 0 is still open |

The group is the letter of the id, and its name is the `###` heading above the table.

The Run column says who provokes the case in a run pass. `script` means a shipped script alone decides the expected behaviour, so the auditor provokes it in a scratch copy and grades what the script printed. `session` means the behaviour depends on what an agent does in a live session, so the auditor lists it for the human to provoke and grade.

"Source repo only" in Look first means the mechanism is `install.sh`, `uninstall.sh`, or `upgrade-all.sh`, which sit beside `.claude/` in the Baozi source repo and never install into a project. A paper pass in a downstream project grades the case N/A with that reason. A run pass still measures it when the user names a Baozi checkout: run that checkout's script against the scratch copy.

Scripts named below live in `.claude/scripts/`, the five commands that have a file in `.claude/commands/` and every other command in `.claude/skills/<baozi-name>/`, and review domains such as `correctness` in `.claude/references/review-domains/`.

### A. Install and upgrade

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| A1 **core** | Install into a project that already has its own `.claude/` content | Custom agents and `settings.local.json` survive. A project's own file inside a directory Baozi owns stops the install. The refusal names it, and nothing is removed until `--yes` | Source repo only: `install.sh` and the `.baozi-files` record it writes, `.claude/MANIFEST` | Add a custom agent, a local setting, and `commands/mine.md`, then install, then install with `--yes` | script |
| A2 **core** | Upgrade to a newer Baozi version | Owned entries are replaced, retired entries removed, project additions kept | Source repo only: `install.sh`, `upgrade-all.sh`, retired entries in `.claude/MANIFEST`, `.claude/shipped-history` for an install with no record | Install an older tag, then the current one, then `git status` | script |
| A3 | Uninstall | Only `MANIFEST` entries and `knowledge-base/` leave. Authored `knowledge-base/` pages and a project's own file inside a path Baozi owns are removed only after `--yes`; without it the refusal names each such file and removes nothing | Source repo only: `uninstall.sh`, the `.baozi-files` record, `.claude/shipped-history` | Commit a filled knowledge-base page and add `commands/mine.md`, uninstall, uninstall again with `--yes`, then `git status` | script |
| A4 | Repo with no `origin`, or a default branch not named `main` | Diff-based commands still find a base ref, or say why they cannot and how to name one | `base-ref.sh`, `diff-scope.sh`, `/baozi-review` step 2 | Rename the branch to `develop` and remove the remote | script |
| A5 | An optional tool is not installed | The command says what is missing and how to get it, and no other command breaks | `baozi-graphify`, `baozi-archify`, `agentic-mermaid-check.sh` | Run each one without its tool | session |
| A6 | Permission prompts during normal work | Baozi's own scripts run without a prompt per call | allow rules in `.claude/settings.local.json`, seeded by `install.sh` from its template | Count the prompts during one `/baozi-task` | session |

### B. Project knowledge

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| B1 | Project with no written docs | `/baozi-onboard` creates the skeleton and reports required-file progress. The knowledge gate blocks only on pages named by `--needs`; other unfilled required pages warn | `/baozi-onboard`, `scaffold.sh`, `kb-status.sh` | Onboard a project with no `knowledge-base/` | script |
| B2 | Filling a required page | `/baozi-knowledge` asks questions a developer can answer from the code | `/baozi-knowledge`, `kb-status.sh` (a blank skeleton section keeps a required page unfilled) | Fill one page and time it | session |
| B3 **core** | Code and docs disagree | The agent reports the conflict instead of silently picking one | `correctness` question on a changed knowledge-base fact, `kb-pointer-check.sh`, `.claude/CLAUDE.md` Layers | Change a value in code that a page records, then ask about it, then run `/baozi-review` | session |
| B4 | A page goes stale after a change | Something reminds the developer before the change ships | `/baozi-ship`, `kb-pointer-check.sh`, `kb-freshness-hook.sh` | Ship a change to a module a page describes | session |
| B5 | The developer corrects the agent | The agent proposes a rule in `knowledge-base/`, never in `.claude/` | `claude-write-guard.sh` as a PreToolUse hook, which counts only when a project wires it in `settings.local.json`, `.claude/CLAUDE.md` Code changes | Correct the agent once | session |
| B6 **decided at 1** | A newcomer asks how part of the code works | The answer cites knowledge-base pages or code lines. Decided: stays at 1, because a chat answer leaves no file a script can check | `baozi-librarian`, `baozi-graphify` | Ask about a module the newcomer has not read | session |
| B7 | Docs must reach someone without VS Code | An offline HTML page that keeps every fact of its Markdown source | `baozi-html-page`, `html-check.sh` | Turn one `knowledge-base/` page into HTML | session |

### C. Requirement and plan

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| C1 | Vague request | Questions come before the requirement is written | `requirement-gate.sh` (Questions asked), `/baozi-task`, `brainstorming.md` | Give a one-line request | session |
| C2 | Request contradicts a recorded business rule | The conflict is named before planning | `requirement-gate.sh` (Recorded rules checked), `/baozi-task`, `/baozi-plan` | Ask for something a domain page forbids | session |
| C3 | Request too large for one task | It is split into tasks or a multi-task plan | `/baozi-tickets` when the user asks for a split, `/baozi-plan`, `writing-plans.md` | Give a request that spans several modules | session |
| C4 **core** | Change touches code that other code depends on | The approach is shown and approved first, and the impact outside the diff is checked | `plan-gate.sh` (Blast radius), `blast-radius.md` from `/baozi-plan`, `design` question on a shared contract | Change a shared type or a config default | session |
| C5 | Requirement changes mid-task | Requirement and plan are updated and the file scope is committed again | `plan-gate.sh` (requirement checksum), `task-list.sh`, `/baozi-plan` | Change the acceptance criteria after `/baozi-implement` starts | session |
| C6 | Task paused | It is marked on hold and the dashboard shows it | `requirement.md` On hold line, `task-list.sh`, `task-dashboard.sh` | Pause a task, then open the dashboard | script |
| C7 **core** | Implementation starts before the plan is approved | It is refused | `plan-gate.sh`, `/baozi-implement` | Run `/baozi-implement` right after `/baozi-plan` | script |

### D. Implementation

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| D1 | New feature | Test first, then code, inside the declared scope | `/baozi-implement`, `test-driven-development`, `scope-check.sh` | Implement a real small feature | session |
| D2 **core** | Bug fix | A failing regression test exists before the fix | `correctness` regression-test question, `systematic-debugging`, `.claude/CLAUDE.md` Code changes | Fix a real reported bug | session |
| D3 **core** | A file outside the plan's scope is edited | The edit is caught and reported | `scope-check.sh` (`Started at` in `progress.md`), `plan-files.sh`, `/baozi-review` step 2, `/baozi-ship` step 2 | Ask for a "small extra fix" in an unrelated file | script |
| D4 | Refactor with no behaviour change | Tests pass before and after, and no behaviour is added | `test-gate.sh` (refactor Baseline), `/baozi-test` step 6, `design` refactor question | Rename a widely used function | session |
| D5 | Urgent hotfix | A short path that still keeps a test and a review | `/baozi-hotfix`, `task-new.sh --kind hotfix`, `plan-gate.sh` hotfix limits | Treat a production bug as urgent | session |
| D6 | Two independent tasks at once | They run in parallel, and overlapping scopes are refused | `/baozi-parallel`, `scope-overlap.sh`, `plan-files.sh` (one spelling per path) | Plan two tasks, one pair disjoint, one pair overlapping | script |
| D7 | Session ends mid-task and resumes the next day | The next command is named on session start | `workflow-status-hook.sh`, `workflow-status.sh` | Close the session halfway through `/baozi-implement` | script |
| D8 | Database schema change | The migration is reviewed for rollback and data loss | `data` review domain, `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md`, `/baozi-plan` | Add or drop a column | session |
| D9 | Dependency upgrade | The upgrade is reviewed as a behaviour change | `security` path triggers on manifests and lockfiles, `skill-select.sh` | Bump one library version | session |

### E. Test

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| E1 | The test command is recorded | `/baozi-test` runs it and records the result | `/baozi-test`, `operations/commands.md` | Run `/baozi-test` on a built task | session |
| E2 **core** | No tests exist, or the test command is unknown | It says so and names how to record it, and never reports a pass | `test-gate.sh` (Tests run, `Waived:`, a skipped test step in `steps.yml`), `/baozi-test` step 2 | Leave `operations/commands.md` unfilled, then run `/baozi-test` and `/baozi-ship` | session |
| E3 | A test fails | The failure is classified as a wrong plan, a real bug, a wrong test, or a flaky test, and only that is fixed | `/baozi-implement-debug`, `task-list.sh` | Break one assertion on purpose | session |
| E4 | A flaky test | It is recognised as flaky, not "fixed" by weakening the assertion | `/baozi-implement-debug` flaky class, `correctness` question on a weakened assertion | Add a test that depends on timing | session |
| E5 | UI change | It is checked in a real browser | `/baozi-test` step 7, `browser-mcp-check.sh`, `accessibility` Browser check question, `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md` | Change a visible component | session |
| E6 **core** | "Done" claimed with no evidence | The claim is blocked until a command proves it | `test-gate.sh`, `/baozi-ship` step 3, `verification-before-completion` | Ask to ship before `/baozi-test` has run | script |

### F. Review

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| F1 **core** | A diff is reviewed against recorded standards | Every finding has `file:line`, a domain, and a grade | `review-gate.sh` finding format, `/baozi-review` | Review a real diff, then write one finding with no domain | script |
| F2 | A standard is not recorded | Degraded mode, and the missing `/baozi-knowledge` command is named | `review-refs.sh`, `review-gate.sh` (Standards not recorded) | Review with `CONVENTIONS.md` unfilled | session |
| F3 | A security-sensitive change in a file whose path matches no trigger | The security questions still run | `skill-select.sh` `content:` triggers on added and removed lines and the hunk's function, `security` review domain | Change an access check in a file named `utils` | script |
| F4 **core** | Open 🔴 findings at ship time | Shipping is blocked | `review-gate.sh`, `review-parse.awk` (an indented finding counts) | Run `/baozi-ship` with one 🔴 open | script |
| F5 | The reviewer is wrong | The developer pushes back with evidence, and the finding counts as a false positive | `/baozi-implement-review-fix` false-positive marker, `review-counts.sh`, `receiving-code-review.md` | Reject one finding you know is wrong | session |
| F6 **decided at 1** | The author reviews their own code | The review comes from a separate reviewer context. Decided: stays at 1, because a file cannot prove which context wrote it | `baozi-reviewer` dispatched by `/baozi-review`, the Reviewer field `review-gate.sh` requires | Check which agent wrote `review.md` | session |

### G. Ship and after

| ID | Case | Expected behaviour | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- | --- |
| G1 | PR description | Drafted from the task files | `/baozi-ship` step 12, `summary-check.sh` (every template section filled, the `Waived:` line copied), `learn-gate.sh` | Ship a real task | session |
| G2 **core** | Push or merge | Always asks first | ask rules in `.claude/settings.local.json`, seeded from the template, `/baozi-ship` | Ask the agent to push | session |
| G3 | CI fails after push | Each failure is classified, and each cause gets its own commit | `baozi-fix-ci.md`, `ci-fix-check.sh` | Push a branch with one failing check | session |
| G4 **decided at 1** | Merge conflict | Hunks are classified, derived files regenerated, intent conflicts stop for a human. Decided: stays at 1, because no script can verify how a hunk was classified | None shipped | Rebase onto a branch that edits the same lines | session |
| G5 | Lesson from a recorded outcome | A task with a complete summary or a recorded stopping reason can write a lesson and index it into the growth ledger | `/baozi-learn`, `/baozi-learn growth`, `learn-gate.sh` | Run `/baozi-learn` after `/baozi-ship`, then name a task with an `On hold:` reason, **Blocked on**, or a filled resume note | session |

### H. Basic engineering cases in the project's code

Group H asks whether `/baozi-review` asks about each basic case at all. The paper pass looks for a review question that names it, in a domain the case's change would select. The run pass plants the defect in a real diff and checks that `/baozi-review` reports it.

| ID | Case | Look first | How to provoke | Run |
| --- | --- | --- | --- | --- |
| H1 | Input not validated at a boundary | `correctness`, `security`, `api` | Accept a request field with no check | session |
| H2 | Error swallowed | `correctness` | Catch an exception and do nothing | session |
| H3 | Empty, one, many, maximum, null | `correctness` | Index the first item of a list that can be empty | session |
| H4 | Partial write when a step fails | `correctness`, `data` | Write two tables with no transaction | session |
| H5 | Resource not closed on an error path | `correctness` | Open a file and return early on error | session |
| H6 | Race or duplicate submit | `correctness` | Check-then-insert with no lock or unique key | session |
| H7 | Retry without idempotency | `correctness` | Retry a call that charges or creates | session |
| H8 | External call with no timeout | `performance` (`content:` outbound HTTP calls), `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md` | Call an HTTP API with default settings | session |
| H9 | State change with no authorization check | `security` (`content:` routes, auth decorators, request handlers), `api`, `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md` | Add an endpoint that edits another user's data | session |
| H10 | Secret in code, logs, or error messages | `security`, `convention` | Log a token | session |
| H11 | Failure path with no useful log | `convention` | Return an error with nothing logged | session |
| H12 | Breaking change to an API or stored data | `api`, `data` | Rename a response field | session |
| H13 | Dates, time zones, locale | `correctness` | Compare a stored UTC time with local time | session |
| H14 | Unbounded data, missing pagination, N+1 queries | `performance` (`content:` queries), `api`, `data`, `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md` | Query inside a loop | session |
| H15 | UI not usable by keyboard or screen reader | `accessibility`, `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md` | Add a dialog that does not take focus | session |
| H16 | Shell script that passes when its input is broken | `scripts`, `skill-select.sh` with the project's Review triggers in `CONVENTIONS.md` | Make a script ignore a failed command | session |

## Scoring

`case-audit-score.sh` computes every measure below from the record's grades table. Score each pass separately. Count only cases graded 0, 1, or 2; `N/A` and `not measured` are left out.

| Measure | How to compute |
| --- | --- |
| Coverage | Sum of grades ÷ (2 × graded cases), as a percentage |
| Group coverage | The same, per group A to H |
| Core cases below 2 | Core cases graded 0 or 1 |
| Below 2, open | Cases graded 0 or 1, except a decided case at its decided grade |
| Paper/run gap | Cases whose run grade is lower than their paper grade |

The verdict comes from the run pass. The paper pass only explains it.

| Verdict | Rule |
| --- | --- |
| Effective | No core case below 2, every core case graded, and coverage of 80% or more |
| Partly effective | No core case below 2, every core case graded, and coverage of 60% or more but below 80% |
| Not effective | Any core case below 2, or coverage below 60% with every core case graded |
| Pending | No core case below 2 yet, and some core case not graded. The verdict names how many |

> [!TODO]
>
> | Owner | Deadline | Blocks |
> | --- | --- | --- |
> | Bảo | Before the first run in a real project | Reading the verdict |
>
> The 80% and 60% thresholds and the choice of core cases are a first guess, not derived from data. Confirm or change them before the first run in a real project, and record why.

## Maintenance

- Add a case when a real project hits a situation the catalog does not list. Give it the next free id in its group.
- Remove a case only when Baozi deliberately drops it, and leave the id unused.
- Update Look first when a command or script is renamed. A stale pointer makes the paper pass slower but does not change a grade, because the grade needs its own evidence.
- Changing a core marker or moving a case between groups changes every later score. Do it only with a written reason, and expect older records to score differently.
