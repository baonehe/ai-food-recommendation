# Feedback entry

The shape of one feedback entry about Baozi, filed as one work item in the Plane project `$BAOZI_HOME/feedback.yml` names. `.claude/scripts/feedback-item.sh` checks the fields and prints the work item. The agent creates it through the plane MCP tools. Nothing is written to disk, so feedback never reaches a client's `git push`.

## Fields

| Field | Who fills it | What goes in it |
| --- | --- | --- |
| Date | the script | Today |
| Project | the script, unless given | The project directory's name |
| Baozi version | the script | `.claude/VERSION` of the install that ran the script |
| Situation | the user | What they were doing, in their words. Required |
| Tried | the user | The command or step they ran |
| Baozi did | the user | What Baozi printed, refused, or wrote |
| Friction | the user | What went wrong for them. Required |
| Severity | the user | `blocker`, `annoying`, or `idea` |
| Proposed change | the user | What Baozi should do instead, if they know |
| Catalog case | the user | An id from `.claude/skills/baozi-audit/catalog.md`, or `new case` when no case fits |

`blocker` means the work stopped and Baozi offered no way on. `annoying` means the work went on, at a cost. `idea` means nothing broke and something could be better.

A field the user left empty is written as `none given`, except Situation and Friction, which the script refuses to leave empty. An entry with neither says nothing a maintainer can act on.

## Work item

`feedback-item.sh` prints each field of the work item as one `key=value` line, the description as `description_html`. Create the work item with exactly those values. Its `external_id` finds a second filing of one entry before it is created.

The script seeds `$BAOZI_HOME/feedback.yml` from `.claude/templates/developer/feedback.yml` on first use, and refuses every entry until `project` is set.

## Input

`feedback-item.sh` takes each field as a flag, or reads these lines on stdin when no field flag is given:

```text
- Situation: ...
- Tried: ...
- Baozi did: ...
- Friction: ...
- Severity: annoying
- Proposed change: ...
- Catalog case: E2
```

## Entry block

<!-- feedback-entry:start -->
- Date: {{DATE}}
- Project: {{PROJECT}}
- Baozi version: {{VERSION}}
- Situation: {{SITUATION}}
- Tried: {{TRIED}}
- Baozi did: {{DID}}
- Friction: {{FRICTION}}
- Severity: {{SEVERITY}}
- Proposed change: {{PROPOSED}}
- Catalog case: {{CASE}}
<!-- feedback-entry:end -->

## Related

- `.claude/skills/baozi-assistant/SKILL.md`
- `.claude/skills/baozi-plane/mcp.md`
