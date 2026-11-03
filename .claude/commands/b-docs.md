---
name: b-docs
description: Write one document, such as a flow, report, or estimate, from its template, then check its layout and rendered page
argument-hint: "[what the document is about]"
---

# /b-docs [what the document is about]

Hands the request to the `bao-docs` skill.

## Steps

1. Invoke the `bao-docs` skill (Skill tool) with the argument exactly as given: `$ARGUMENTS`. With no argument, the skill asks what the document is for.
2. Relay the skill's report, including every check it skipped and why.

## Rules

- Never write inside `.claude/`.

## Output shape

    ✓ docs/flows/password-reset.md (Flow)
      layout-check.sh: clean · rendered check: done
