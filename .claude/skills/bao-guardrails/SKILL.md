---
name: bao-guardrails
description: Choose stack-aware pre-commit hooks and module-boundary checks when a project needs local guardrails.
---

# Choose project guardrails

Read the project's manifests, lockfiles, CI, `knowledge-base/ARCHITECTURE.md`, and `knowledge-base/operations/commands.md`. Then read only the matching section of [references/recipes.md](references/recipes.md).

Prefer an existing runner or dependency. Keep the hook fast, derive boundaries from recorded architecture, and pin every added tool. An existing project preserves its exact current violations in a baseline; a new project starts green. The boundary check must reject a temporary deep import and pass after its removal.

`/b-guardrails` owns approval and execution. Before its explicit yes, propose paths and commands only. Do not install anything or write project files.
