---
name: autonomy-level-shell
event: bash
action: block
pattern: \.claude/autonomy\.yml|(^|[^/[:alnum:]_.-])autonomy\.yml
unless: ^[[:space:]]*(ls|cat|head|tail|wc|grep|test)[[:space:]][^<>|;&$`()\]*$
---
# autonomy-level-shell

This command names `.claude/autonomy.yml`, which sets how much Claude may approve without asking. The level is the user's choice, so Claude never writes it from the shell. The rule reads the command as text, so it lets through only a one-line `ls`, `cat`, `head`, `tail`, `wc`, `grep`, or `test` with no redirect, pipe, chain, or substitution, and blocks every other command.

Read the file with the Read tool. To change the level, give the user this command to type, then have them edit `level:` in their own editor:

`! cp .claude/templates/autonomy.yml .claude/autonomy.yml`
