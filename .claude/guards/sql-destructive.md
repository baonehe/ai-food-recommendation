---
name: sql-destructive
event: bash
action: block
pattern: (^|[;&|])[[:space:]]*((psql|mysql|mariadb)([[:space:]]+[^;&|]*)?[[:space:]]+(-c|-e|--command|--execute)([[:space:]]+|=)["']?|sqlite3[[:space:]]+[^[:space:];&|]+[[:space:]]+["']?)([Dd][Rr][Oo][Pp][[:space:]]+[Tt][Aa][Bb][Ll][Ee]|[Tt][Rr][Uu][Nn][Cc][Aa][Tt][Ee])([[:space:];&|]|$)|(^|[;&|])[[:space:]]*([Dd][Rr][Oo][Pp][[:space:]]+[Tt][Aa][Bb][Ll][Ee]([[:space:];&|]|$)|[Tt][Rr][Uu][Nn][Cc][Aa][Tt][Ee][[:space:]]+([Tt][Aa][Bb][Ll][Ee][[:space:]]+)?([Oo][Nn][Ll][Yy][[:space:]]+)?["`]?[A-Za-z_][A-Za-z0-9_$."`]*([[:space:]]*([;&|,]|$)|[[:space:]]+([Cc][Aa][Ss][Cc][Aa][Dd][Ee]|[Rr][Ee][Ss][Tt][Rr][Ii][Cc][Tt]|[Rr][Ee][Ss][Tt][Aa][Rr][Tt]|[Cc][Oo][Nn][Tt][Ii][Nn][Uu][Ee])([[:space:];&|]|$)))
---
# sql-destructive

This command can delete database tables or their rows. Ask the user to run it themselves with `! <command>`.

## Related

- [The guard hook](../scripts/guard-hook.sh)
