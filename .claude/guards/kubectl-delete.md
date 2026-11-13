---
name: kubectl-delete
event: bash
action: block
pattern: (^|[;&|])[[:space:]]*kubectl([[:space:]]+[^[:space:];&|]+)*[[:space:]]+delete([[:space:];&|]|$)
---
# kubectl-delete

This command deletes cluster resources. Ask the user to run it themselves with `! <command>`.

## Related

- [The guard hook](../scripts/guard-hook.sh)
