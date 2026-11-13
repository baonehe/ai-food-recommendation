---
name: git-no-verify
event: bash
action: block
pattern: git([[:space:]][^;&|]*)?[[:space:]]((commit|push|merge|cherry-pick|rebase|am)([[:space:]][^;&|]*)?[[:space:]]--no-v(e|er|eri|erif|erify)?|commit([[:space:]][^;&|]*)?[[:space:]]-[a-bd-ln-sv-zA-BD-EG-RT-Z]*n[a-zA-Z]*)([[:space:]=]|$)
---
# git-no-verify

This skips the project's git hooks, which run checks Baozi gates rely on. Run the command without `--no-verify` or `-n`, and fix what the hook reports. If the user asked for the bypass in so many words, ask them to run it themselves with `! <command>`.

A `-n` written inside a quoted commit message also matches, because the rule reads the command as text. Rephrase the message or pass it with `-F <file>`.
