# Data model: {{NAME}}

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

> The columns, keys and the project's default soft-delete and timestamp rules live in the schema and models themselves, and migration policy in `CONVENTIONS.md`. Say here only what the code cannot say about this one table.

## What this row represents in the business
<!-- What it means to the business, not what the columns are. A good answer
     is checkable against a support ticket, e.g. "one row per line item a
     customer has agreed to pay for," not "stores order data." -->

## Fields whose meaning is not obvious from the name
<!-- Only the fields a reader would get wrong by guessing. A row that
     restates what the column name already says wastes the reader's time; a
     missing row means someone reads `status = 3` as "active" when it means
     "pending refund."
     Example: status | 3 means pending refund, not active, despite the enum
     order suggesting otherwise -->

| Field | What it actually means |
| --- | --- |

## What it points at, and what points at it
<!-- Foreign keys in both directions, with the cardinality, such as one-to-many or
     many-to-many through a join table. Missing the cardinality is what lets
     someone write a query assuming one row where there are actually many,
     and the bug shows up as "duplicate" rows in a report.
     Example: order_id → orders | many-to-one | one order has many of these -->

| Related table | Direction | Cardinality |
| --- | --- | --- |

## How a row is created, changed, and removed
<!-- What triggers each transition and who or what performs it. A missing
     row here is the reason someone "fixes" data by hand in a way the
     application never does, and the fix itself becomes the next bug.
     Example: created | checkout completes | changed | refund approved sets
     status=refunded | removed | never, see soft-delete row below -->

| Event | Trigger | Effect |
| --- | --- | --- |

## Where this table breaks the project's default conventions
<!-- Only fill this in if it deviates from what the rest of the schema does,
     such as a different soft-delete rule, a timestamp in a different timezone, or a
     naming exception. Leave it blank if it follows the defaults; a filled
     row here is what stops someone applying the general rule to a table
     that does not follow it. -->

| Convention | How this table differs | Why |
| --- | --- | --- |

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
