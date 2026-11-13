---
name: env-dump
event: bash
action: block
pattern: (^|[;&({`]|(^|[^\\])[|])[[:space:]]*(((/usr)?/bin/)?(bash|sh)[[:space:]]+-c[[:space:]]+['"]?|sudo[[:space:]]+|docker([[:space:]]+compose|-compose)?[[:space:]]+exec[[:space:]]+[^[:space:];&|]+[[:space:]]+|kubectl[[:space:]]+exec[[:space:]]+[^[:space:];&|]+[[:space:]]+--[[:space:]]+)*((((/usr)?/bin/)?env([[:space:]]+(-0|--null))?|set)[[:space:]]*([;&|<>)`'"]|$)|((/usr)?/bin/)?printenv([[:space:]]([^;&|>]|2>)*)?([;&|)`'"]|$)|docker([[:space:]]+|-)compose([[:space:]][^;&|]*)?[[:space:]]config([[:space:]][^;&|]*)?[[:space:]]--environment([[:space:]=;&|'"]|$)|(export[[:space:]]+-p|declare[[:space:]]+(-p|-x)|cat[[:space:]]+/proc/(self|[0-9]+)/environ)([[:space:];&|<>)`'"]|$))
---
# env-dump

This prints environment variables into the conversation, and they often hold tokens and keys. To check whether a variable is set, run `printenv VAR >/dev/null` and read the exit code, or put `${VAR:+SET}` in the command. To use a value, write `$VAR` in the command so the shell expands it and nothing prints. If the user asked for the dump in so many words, ask them to run it themselves with `! <command>`.

The guard also blocks dumps wrapped in `bash -c`, `sh -c`, `sudo`, `docker exec`, `docker compose exec`, `docker-compose exec`, or `kubectl exec pod --`. It blocks `export -p`, `declare -p`, `declare -x`, and `cat /proc/self/environ` or `/proc/<pid>/environ`. These wrappers can appear together.

A line that holds only `env`, `printenv`, or `set` also matches inside a heredoc or a quoted multi-line string. Write that text to a file and read the file.
