# Feedback entry

The shape of one feedback entry about baoOS, filed as one work item in the Plane project `$BAOOS_HOME/feedback.yml` names. `.claude/scripts/feedback-item.sh` checks the fields and prints the work item. The agent creates it through the plane MCP tools. Nothing is written to disk, so feedback never reaches a client's `git push`.

## Fields

| Field | Who fills it | What goes in it |
| --- | --- | --- |
| Date | the script | Today |
| Project | the script, unless given | The project directory's name |
| baoOS version | the script | `.claude/VERSION` of the install that ran the script |
| Situation | the user | What they were doing, in their words. Required |
| Tried | the user | The command or step they ran |
| baoOS did | the user | What baoOS printed, refused, or wrote |
| Friction | the user | What went wrong for them. Required |
| Severity | the user | `blocker`, `annoying`, or `idea` |
| Proposed change | the user | What baoOS should do instead, if they know |
| Catalog case | the user | An id from `.claude/skills/bao-case-audit/catalog.md`, or `new case` when no case fits |

`blocker` means the work stopped and baoOS offered no way on. `annoying` means the work went on, at a cost. `idea` means nothing broke and something could be better.

A field the user left empty is written as `none given`, except Situation and Friction, which the script refuses to leave empty. An entry with neither says nothing a maintainer can act on.

## Work item

| Work item field | Value |
| --- | --- |
| Project | `project` in `$BAOOS_HOME/feedback.yml`, a Plane identifier such as `AIPER` |
| State | `state` in the same file, `Todo` when unset |
| Name | The project, a colon, and the Friction's first sentence cut at 120 characters, such as `my-app: The waiver was hard to find` |
| Priority | `high` for blocker, `medium` for annoying, `low` for idea |
| `external_source` | `baoos-feedback` |
| `external_id` | `<project>/<date>/<checksum of Situation and Friction>`, so a second filing of one entry is found before it is created |
| Description | The entry block below as one HTML list, with `&`, `<`, and `>` escaped |

The script seeds `$BAOOS_HOME/feedback.yml` from `.claude/templates/developer/feedback.yml` on first use, and refuses every entry until `project` is set.

## Input

`feedback-item.sh` takes each field as a flag, or reads these lines on stdin when no field flag is given:

```text
- Situation: ...
- Tried: ...
- baoOS did: ...
- Friction: ...
- Severity: annoying
- Proposed change: ...
- Catalog case: E2
```

## Entry block

<!-- feedback-entry:start -->
- Date: {{DATE}}
- Project: {{PROJECT}}
- baoOS version: {{VERSION}}
- Situation: {{SITUATION}}
- Tried: {{TRIED}}
- baoOS did: {{DID}}
- Friction: {{FRICTION}}
- Severity: {{SEVERITY}}
- Proposed change: {{PROPOSED}}
- Catalog case: {{CASE}}
<!-- feedback-entry:end -->

## Related

- `.claude/skills/bao-assistant/SKILL.md`
- `.claude/skills/bao-plane/SKILL.md`
