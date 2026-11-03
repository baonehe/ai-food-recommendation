---
name: b-guardrails
description: Propose and configure stack-aware pre-commit and module-boundary checks
disable-model-invocation: true
---

# /b-guardrails

Adds committed guardrails that fit this project's stack. It configures a pre-commit hook and a module-boundary check, then proves both without changing product behaviour.

## Steps

1. Read `knowledge-base/ARCHITECTURE.md`, `CONVENTIONS.md`, `operations/commands.md`, package manifests and lockfiles, existing hook configuration, and CI. Stop with `→ Next: /b-knowledge` when ARCHITECTURE.md or the recorded commands are still unfilled.
2. Invoke the `bao-guardrails` skill (Skill tool). Read only the stack recipe it selects. Prefer a hook runner or boundary tool the project already uses. Do not install a tool, run an install command, or write a file yet.
3. Classify the project as new when it has no tracked application code, otherwise existing. Derive module edges from ARCHITECTURE.md. Propose the smallest boundary rules that enforce those recorded edges; do not invent layers or dependencies.
4. Prepare one proposal that names:
   - the hook runner, boundary tool, and pinned versions
   - every install and verification command
   - every file the command will create or modify outside `.claude/`, including manifests, lockfiles, hook configuration, boundary configuration, a baseline, `knowledge-base/CONVENTIONS.md`, and the temporary invalid-import probe
   - the fast recorded checks the pre-commit hook will run
   - the exact `Module boundary check:` command to record
   - for an existing project, how current violations become a checked-in baseline; for a new project, how every rule starts green
5. Show the proposal and ask `Apply these guardrails and these file changes: yes, or what would you change?` On anything but an explicit yes, write nothing and run no install command. Revise and ask again when the user changes the proposal.
6. After the yes, apply only the proposal. Stop and ask again before any install or generated output would write a path the approved list did not name. Never write directly into `.git/hooks`; use committed configuration that installs or drives the hook.
7. Run each hook command directly. Run the module-boundary command against the project:
   - A new project must pass with no ignored violation.
   - An existing project records its current violations in the approved baseline, then passes. The baseline is the exact current set, not a wildcard or a disabled rule.
8. Create the approved temporary probe with one deep import that crosses a recorded boundary. Run the module-boundary command and require it to fail for that import. Delete the probe, run the command again, and require it to pass. A tool that cannot show both results is not configured.
9. Write the approved command into the `Module boundary check:` line in `knowledge-base/CONVENTIONS.md`. Run the pre-commit hook once over the changed files. Report the files, versions, passing commands, expected probe failure, and baseline count.

## Rules

- Only the user invokes this command.
- Every file write outside `.claude/` waits for the explicit yes in step 5. This includes package manifests, lockfiles, generated configuration, baselines, knowledge-base files, and temporary probes.
- Never install a global tool. Use the project's existing dependency mechanism and pin the version.
- Keep hooks fast. Use the recorded lint and narrow check commands; leave a slow full suite in CI unless the user chooses it in the proposal.
- Do not weaken an existing check to make setup pass.

## Output shape

    ✓ Pre-commit: <runner>, <commands>
    ✓ Module boundaries: <tool>, <command>
    ✓ Current code: pass (<n> baselined violations for an existing project)
    ✓ Invalid import probe: failed as expected, then removed

    Changed: <approved paths>

    → Next: /b-task
