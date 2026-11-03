---
name: autonomy-level
event: file
action: block
pattern: (^|/)\.claude/autonomy\.yml$
---
# autonomy-level

This writes `.claude/autonomy.yml`, which sets how much Claude may approve without asking. The level is the user's choice, so Claude never sets it, raised or lowered.

Give the user this command to type, then have them edit `level:` in their own editor:

`! cp .claude/templates/autonomy.yml .claude/autonomy.yml`
