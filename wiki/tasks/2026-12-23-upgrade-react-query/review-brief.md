# Review brief of upgrade-react-query

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Round `1`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

It moves the frontend's data-fetching library, `@tanstack/react-query`, from 5.105.3 to 5.108.9, and is meant to change nothing a visitor sees.

```mermaid
flowchart TD
  M["package.json and package-lock.json name 5.108.9"] --> C["npm ci installs react-query and query-core 5.108.9"]
  C --> P["Providers: one QueryClient with the library's defaults"]
  P --> H["Home page: asks for the schema version, never stale"]
  P --> F["Footer: checks the database"]
  F --> V{"60 s since the last check started, and tab visible?"}
  V -->|yes| F
  V -->|tab hidden| W["Skip the check"]
  W --> V
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Has CI passed? → Not yet · no pull request exists, so only the local check, 334 tests, and production build have passed.
- (!) Does someone watch the release? → Nobody named · `wiki/SCOPE.md` has no section on how a release reaches production or what triggers a rollback.
- Does any app code change? → No · the diff touches the version range and the two `@tanstack` lockfile entries, and no source or test file.
- Does the footer still follow an outage in a real browser? → Yes · `live/drive.log` shows it change 59.8 s after Postgres stopped, 59.6 s after it came back, and 59.9 s after the backend stopped, against a limit of 70 s.
- Are the new packages the ones npm published? → Yes · `npm audit signatures` verified all 642 audited packages, and both lockfile addresses stay on `registry.npmjs.org`.
- Must developers do anything after pulling? → Yes, restart · `node_modules` is a container volume, so 5.108.9 arrives when the `frontend` container starts again and runs `npm ci`.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Lockfile-only upgrade to an exact version

A manifest gives the range of versions a project accepts, and a lockfile records the exact version and content hash of every package. npm can rewrite both files without installing anything, so the diff can be read before any new code arrives.

The plan runs `npm install --package-lock-only @tanstack/react-query@5.108.9` in the `frontend` container. Naming the version means a later release cannot move the target. The range became `^5.108.9`, and only `react-query` and the `query-core` it depends on changed version.

### Registry signature check

The npm registry signs each version it publishes. `npm audit signatures` checks those signatures for the installed packages, and also checks attestations, which link a package to the build that made it.

It ran with 5.108.9 installed and reported no invalid or missing signature, with 217 attestations verified. It shows that the packages were not altered after publishing. It cannot show that a properly signed release is free of malicious code.

### Live drive through a real outage

A live drive runs the real app in a real browser and breaks a service on purpose, which tests with a fake network cannot do.

`live/drive.mjs` kept one visible tab open without a reload and stopped each service just after a check finished, which gives the longest wait. Checks started 60.0 s apart, as the footer's `refetchInterval` asks.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

Visitors should notice nothing, and developers get the new version when their `frontend` container next starts.

```mermaid
flowchart LR
  subgraph Before
    B1["Frontend starts"] --> B2["npm ci installs 5.105.3"]
    B2 --> B3["Schema version, and a footer checked every 60 s"]
  end
  subgraph After
    A1["Frontend starts"] --> A2["npm ci installs 5.108.9"]
    A2 --> A3["Same schema version, and same 60 s footer"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- 5.108.9 was published on 2026-12-18, so a fault in it may not be reported yet.
- The changelog the developer pasted is cut off at the end of two entries, 5.108.7 (#12787) and 5.108.1 (#12636), so a detail there could be missed. The source comparison in `progress.md` found no change to the footer's timer code.
- The live drive runs by hand, so CI does not catch a later change that breaks the footer only in a real browser.
- A Vercel preview cannot prove the footer, because the backend refuses preview addresses. The first check against the production backend comes after the deploy.
- `npm audit` still reports 14 vulnerabilities, 2 of them critical, in `cross-spawn` and `vite`. None names a `@tanstack` package, and other dependencies are out of scope.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-23: `@tanstack/react-query` goes first, and `ruff` gets its own later task, since one task moves one package.
- 2026-12-23: The target is 5.108.9, which npm's `latest` tag named that day.
- 2026-12-23: The approved plan installs that exact version. `npm update` was rejected because it would leave the range at 5.105.3 and could take a newer release.
- 2026-12-23: The approved plan allows no source or test edit, and stops the work if a package outside `@tanstack` has to move.
- 2026-12-23: The developer pasted the `query-core` changelog into the build, because the lookup was refused.
- 2026-12-23: The developer ran the live drive and asked that it not be run again, so its log is the proof for the home page and the footer.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A routine upgrade within one major version, where the tests run the real library and the lockfile diff is short enough to read in full.
- **Where it stops.** When the new version renames an API or needs another package to move, the task needs code changes and a wider plan.
- **To practise.** In a temporary copy of the two files, run the lockfile-only install once with an exact version and once with `npm update`, and compare the diffs.

Keywords: `lockfile` · `caret range` · `npm ci` · `registry signatures` · `refetchInterval`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Progress](progress.md)
- [Test report](test-report.md)
- [Review](review.md)
