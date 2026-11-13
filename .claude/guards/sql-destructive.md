---
name: sql-destructive
event: bash
action: block
pattern: (^|[;&|])[[:space:]]*((psql|mysql|mariadb)([[:space:]]+[^;&|]*)?[[:space:]]+(-c|-e|--command|--execute)([[:space:]]+|=)["']?|sqlite3[[:space:]]+[^[:space:];&|]+[[:space:]]+["']?)?([Dd][Rr][Oo][Pp][[:space:]]+[Tt][Aa][Bb][Ll][Ee]|[Tt][Rr][Uu][Nn][Cc][Aa][Tt][Ee])([[:space:];&|]|$)
---
# sql-destructive

This command can delete database tables or their rows. Ask the user to run it themselves with `! <command>`.

## Related

- [The guard hook](../scripts/guard-hook.sh)
