---
name: git-force-push
event: bash
action: block
pattern: (^|[;&|])[[:space:]]*git([[:space:]]+-C[[:space:]]+[^[:space:];&|]+)*[[:space:]]+push([[:space:]]+[^;&|]*)?[[:space:]]+(--force|-f)([[:space:];&|]|$)
---
# git-force-push

A force push can overwrite remote commits. If the user asked for it, ask them to run it themselves with `! <command>`. A push with `--force-with-lease` is allowed.

## Related

- [The guard hook](../scripts/guard-hook.sh)
