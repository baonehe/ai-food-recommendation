---
name: git-discard
event: bash
action: block
pattern: (^|[;&|][[:space:]]*)git([[:space:]]+-C[[:space:]]+[^[:space:];&|]+)*[[:space:]]+(reset[[:space:]]+--hard|clean[[:space:]]+-[[:alnum:]]*f[[:alnum:]]*|branch[[:space:]]+-D|checkout[[:space:]]+(--[[:space:]]+)?\.|restore[[:space:]]+(--[[:space:]]+)?\.)([[:space:];&|]|$)
---
# git-discard

This command can discard uncommitted work. If the user asked for it in so many words, ask them to run it themselves with `! <command>`.
