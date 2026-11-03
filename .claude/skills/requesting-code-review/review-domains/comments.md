---
name: comments
triggers: always
knowledge-refs: CONVENTIONS.md
---

# Comments

Run `sh .claude/scripts/comment-check.sh --list . <task-name>`. It prints every comment the change added, one block a line, leaving out the first comment block of a file when no code line precedes it, and a `/**` block. A trailing comment after code is its own line, and so is a Python docstring, except the first docstring of a file. Sort each one into a kind.

| Kind | What the comment says | Verdict |
| --- | --- | --- |
| Decision | Why this way was chosen, or an outside constraint written as that reason | Keep |
| Code | What the code does, its steps, its history, or the feature, task, or ticket it came from | 🔴 |
| Contract | A public API docstring, a script's usage header, or a license header | Keep |

End the domain's report with one line that counts each kind, such as `Comments: 12 read, 7 decision, 4 code, 1 contract`.

## Blocking 🔴

- Does an added comment say what the code does, list its steps, tell its history, or name the feature, task, or ticket it came from, instead of the reason for a decision?
- Does an added comment run past 2 lines, or name another option it was compared with? `sh .claude/scripts/comment-check.sh . <task-name>` prints both.

## Should fix 🟡

- Could a decision comment say its reason in fewer words?
