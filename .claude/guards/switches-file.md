---
name: switches-file
event: file
action: block
pattern: (^|/)\.claude/switches\.yml$
---
# switches-file

This writes `.claude/switches.yml`, which turns Baozi's hooks and guards off and sets how the flow runs. What stays on is the user's choice, so Claude never writes this file, not even to lift the block that stopped it.

Tell the user which line to change, then have them edit the file in their own editor. If the project has no `switches.yml` yet, give them this command to type first:

`! sh .claude/scripts/switches-init.sh .`
