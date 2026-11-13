# Guardrail recipes

Pick one row from the stack evidence. Prefer a tool already present in a manifest or CI. When no listed tool fits, propose the stack's maintained equivalent and explain how it enforces imports.

| Stack evidence | Pre-commit choice | Module-boundary choice |
| --- | --- | --- |
| JavaScript or TypeScript manifest | Existing Husky, Lefthook, or simple-git-hooks; otherwise the smallest project-local runner compatible with the package manager | dependency-cruiser for declared module edges and forbidden deep imports |
| Python project metadata | Existing hook runner; otherwise pre-commit with the recorded lint and narrow test commands | Import Linter contracts between recorded packages |
| PHP Composer project | Existing hook runner; otherwise CaptainHook with Composer scripts | Deptrac layers and allowed dependencies |
| Ruby bundle | Existing hook runner; otherwise Lefthook or Overcommit with project commands | Packwerk packages when the app uses Rails packages; otherwise a maintained dependency rule the project already supports |
| Go module | Existing hook runner; otherwise Lefthook or pre-commit with Go commands | `internal/` packages first, then depguard rules when ARCHITECTURE.md records stricter edges |
| JVM build | Existing Gradle or Maven hook integration | ArchUnit tests at the highest recorded package boundary |
| .NET solution | Existing repository hook runner | NetArchTest or architecture tests at the recorded namespace boundary |

## Shared recipe

The proposal names the pinned dependency, install command, committed hook config, boundary config, check command, baseline path when needed, and one temporary probe path. Use the package manager the lockfile proves. Do not introduce a second package manager.

The hook calls commands already recorded in `operations/commands.md`. Put only checks fast enough for each commit in it. CI remains the owner of slow suites.

Translate each module row or edge in `ARCHITECTURE.md` into an allow or deny rule. Cover these conditions when the architecture records them:

- public entry points may be imported, internal files may not
- dependency direction follows the recorded layer or module edges
- cycles across modules are forbidden
- test or tooling exceptions name their exact paths

For an existing project, run the boundary tool before enforcement. Use its native baseline when it has one. Otherwise store a stable, sorted snapshot of exact violations and compare the current output against it, failing on any new row. Never baseline a pattern, suppress a whole directory, or turn a rule off.

For a new project, no baseline is allowed. Adjust rules or source until the real tree passes. In both cases, add one temporary forbidden import at an approved path, show that the recorded command fails on it, remove it, and show that the command passes.

## Local-only mode

Local-only mode gives one developer the same checks and never changes a tracked file. Nothing reaches a commit, so the rest of the team sees no change.

- Keep every file in one directory at the repository root, `.guardrails-local/` unless the user names another, and append that directory to `.git/info/exclude`. Check with `git check-ignore` that git ignores it before writing anything else there.
- Run each tool through the stack's one-off runner at a pinned version, such as `npx --yes <package>@<version>`, `uvx <package>@<version>`, or `go run <module>@<version>`. Never add it to a manifest or a lockfile. A row with no one-off runner, such as a JVM build or a .NET solution, has no local-only mode, so say so and offer committed mode.
- Write the hook script to `.guardrails-local/hooks/pre-commit`, make it executable, and run `git config core.hooksPath .guardrails-local/hooks`. When `git config core.hooksPath` already printed a value, or `.git/hooks/pre-commit` exists, the new hook runs that hook first and stops on its failure, so the project's own hook keeps running. Name the earlier value in the proposal.
- Keep the boundary config and any baseline in the same directory.
- The probe is still one temporary file at an approved path, deleted after the check.
- Report how to undo it: restore or unset `core.hooksPath`, delete the directory, and remove its line from `.git/info/exclude`.

## No matching recipe

Do not force a listed ecosystem onto the project. Propose either a maintained boundary tool native to the detected build system or a small repository check that reads imports deterministically. Name how the check represents recorded edges, how current violations are baselined, and how the invalid-import probe proves it.
