---
name: lint-config
event: file
action: block
if_exists: true
pattern: (^|/)(\.eslintrc(\.(js|cjs|json|yml|yaml))?|(eslint|stylelint|commitlint|oxlint)\.config\.(js|mjs|cjs|ts|mts|cts)|\.prettierrc(\.(js|cjs|json|yml|yaml))?|prettier\.config\.(js|cjs|mjs)|\.?biome\.jsonc?|\.?ruff\.toml|\.shellcheckrc|\.stylelintrc(\.(json|yml|yaml|js|cjs|mjs))?|\.markdownlint(\.(json|jsonc|yaml|yml|cjs|mjs)|rc)|\.markdownlint-cli2\.(jsonc|yaml|cjs|mjs)|\.(eslint|prettier|stylelint|markdownlint)ignore)$
---
# lint-config

This changes an existing linter or formatter config, or its ignore file. Loosening a check so the code passes hides the problem the check found. Fix the code instead.

If changing the config is the task, ask the user first. They can turn this rule off by adding `lint-config` to `BAOOS_DISABLED_GUARDS` in the `env` block of `.claude/settings.local.json`. Creating a config file that does not exist yet is allowed. `pyproject.toml`, `tsconfig.json`, and build configs are not checked, because they hold far more than lint settings.
