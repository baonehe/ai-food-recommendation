---
name: rm-dangerous
event: bash
action: block
pattern: (^|[;&|])[[:space:]]*rm[[:space:]]+(-[[:alnum:]]*[rR][[:alnum:]]*f[[:alnum:]]*|-[[:alnum:]]*f[[:alnum:]]*[rR][[:alnum:]]*|(-[rR]|--recursive)[[:space:]]+(-f|--force)|(-f|--force)[[:space:]]+(-[rR]|--recursive))[[:space:]]+([^[:space:];&|]+[[:space:]]+)*["']?(/|~|\$HOME|\$\{HOME\}|\.\.|\*)["']?([[:space:];&|]|$)
---
# rm-dangerous

Recursive forced removal of `/`, `~`, `$HOME`, `..`, or `*` can delete work beyond the task. Ask the user to run it themselves with `! <command>`.

## Related

- [The guard hook](../scripts/guard-hook.sh)
