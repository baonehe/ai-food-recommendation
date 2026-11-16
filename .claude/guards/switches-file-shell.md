---
name: switches-file-shell
event: bash
action: block
pattern: \.claude/switches\.yml|(^|[^/[:alnum:]_.-])switches\.yml
unless: ^[[:space:]]*(ls|cat|head|tail|wc|grep|test)[[:space:]][^<>|;&$`()\]*$
---
# switches-file-shell

This command names `.claude/switches.yml`, which turns Baozi's hooks and guards off and sets how the flow runs. What stays on is the user's choice, so Claude never writes it from the shell. The rule reads the command as text, so it lets through only a one-line `ls`, `cat`, `head`, `tail`, `wc`, `grep`, or `test` with no redirect, pipe, chain, or substitution, and blocks every other command.

Read the file with the Read tool. To change it, tell the user which line to change and have them edit the file in their own editor. If the project has no `switches.yml` yet, give them this command to type first:

`! sh .claude/scripts/switches-init.sh .`
