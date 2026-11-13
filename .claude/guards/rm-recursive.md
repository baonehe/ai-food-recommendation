---
name: rm-recursive
event: bash
action: warn
pattern: (^|[;&|])[[:space:]]*rm[[:space:]]+(-[[:alnum:]]*[rR][[:alnum:]]*f[[:alnum:]]*|-[[:alnum:]]*f[[:alnum:]]*[rR][[:alnum:]]*|(-[rR]|--recursive)[[:space:]]+(-f|--force)|(-f|--force)[[:space:]]+(-[rR]|--recursive))([[:space:];&|]|$)
---
# rm-recursive

Check each target before recursive forced removal. This command deletes directories without a confirmation prompt.

## Related

- [The guard hook](../scripts/guard-hook.sh)
