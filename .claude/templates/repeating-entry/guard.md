---
# A guard rule. guard-hook.sh reads every file in knowledge-base/guards/
# before each Bash, Write, Edit, and MultiEdit call, and warns or denies when
# the pattern matches. Turn it on by setting enabled to true once the pattern
# and the message below are real. Lines starting with # are ignored.
name: {{NAME}}
enabled: false
# bash checks a shell command; file checks a write to a file.
event: bash
# warn lets the call run and shows the message; block denies the call.
action: warn
# An extended regex (grep -E), case-sensitive. Test it with:
#   printf '%s\n' 'the command' | grep -E 'pattern'
pattern: replace-me
# Optional, an extended regex. When the field is one line and matches it too,
# the rule lets the call through, such as a read-only command.
unless:
# bash: command. file: file_path (the default) or content, which is the
# rest of the tool_input JSON as sent, the new text included, still escaped.
field: command
# file only: true matches only a file that already exists.
if_exists: false
---
# {{NAME}}

Replace this with what the model reads when the rule matches: what is wrong with the call, and what to do instead.
