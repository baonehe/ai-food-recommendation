---
name: b-convert-to-html
description: Convert a Markdown file or folder to offline HTML in the theme's colours, with a contents sidebar and search
argument-hint: "<file.md | folder> [--out <path>] [--plain]"
---

# `/b-convert-to-html <file.md | folder> [--out <path>] [--plain]`

Hands the request to the `bao-convert-to-html` skill. Its engine, crossnote, is optional: `install.sh` does not install it, and no other command needs it.

## Steps

1. Invoke the `bao-convert-to-html` skill (Skill tool) with the arguments exactly as given: `$ARGUMENTS`. With no argument, ask which file or folder to convert, and offer `knowledge-base/` when it exists.
2. Relay the skill's report. If it stopped because crossnote is not installed, show the install command and wait for the user's answer.

## Rules

- Never write inside `.claude/`.

## Output shape

    ✓ knowledge-base/tasks/README.md → knowledge-base/tasks/README.html
      Open it in a browser. It works offline.
