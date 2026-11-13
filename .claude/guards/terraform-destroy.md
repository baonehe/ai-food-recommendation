---
name: terraform-destroy
event: bash
action: block
pattern: (^|[;&|])[[:space:]]*terraform([[:space:]]+-[^[:space:];&|]+)*[[:space:]]+destroy([[:space:];&|]|$)
---
# terraform-destroy

This command destroys infrastructure. Ask the user to run it themselves with `! <command>`.

## Related

- [The guard hook](../scripts/guard-hook.sh)
