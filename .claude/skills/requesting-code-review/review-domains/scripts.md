---
name: scripts
triggers: .sh /hooks/ /scripts/ Dockerfile .github/
knowledge-refs: CONVENTIONS.md TESTING.md
---

# Scripts

## Blocking 🔴

- Does a check, gate, or validator pass when it cannot parse its input, or when a command it calls fails, instead of refusing?
- Is a path, filename, or argument expanded unquoted or split on whitespace, so a name with a space or a leading dash changes what runs?
- Is a path taken from input (an argument, a manifest, a file list) joined to a directory without rejecting `..` and absolute paths?
- Does a test write to the developer's real home directory, config files, or global git settings instead of a temporary copy?

## Should fix 🟡

- Does a committed file that starts with a shebang have the executable bit in git?
- Does the script handle a non-ASCII path or a path containing a newline, or does it assume plain ASCII names?
- Does an error message go to a stream or file that exists and that the caller reads?
- Does the script work when started from a directory other than the project root?
- Does a new script or CI step have a test that feeds it a bad input and asserts the exit code and the message?
- Does the script depend on a tool or flag (`jq`, a bash-only feature, a GNU-only option) that the project's target environment may not have?

## Suggestion 🟢

- Would `set -eu`, or the project's equivalent, stop the script on an unset variable or a failed command instead of continuing?
- Does the usage line match the arguments the script accepts?
