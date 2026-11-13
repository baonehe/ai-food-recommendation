---
name: step-skip-mark
event: file
field: content
action: block
pattern: (^|"|[^\\]\\n)[[:space:]]*(requirement|plan|implement|debug|test|review|ship|learn)\.skipped:[[:space:]]*(\\"|['"])?([Yy][Ee][Ss]|[Tt][Rr][Uu][Ee])([^[:alnum:]_-]|$)
---
# step-skip-mark

This writes a line that marks a task step as skipped, in the form `<step>.skipped: yes`. A skip mark lets that step's gate pass with no work done, so the user decides it, not Claude. Baozi never sets a mark.

Do the step, or tell the user which step you cannot do and why. If the user wants it skipped, have them write the `skipped` line and its `reason` line in `steps.yml` in their own editor.
