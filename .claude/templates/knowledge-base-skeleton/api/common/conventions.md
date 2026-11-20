---
tier: week1
---
# API conventions

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Where the response envelope is defined
<!-- The type or serializer that shapes every success and error response.
     This page never pastes an example: the example goes stale the first
     time a field is added, and a client copies the stale one.
     Example: Source: `src/http/envelope.ts` -->

Source: ____

## Null vs omitted fields
<!-- Whether an empty value is sent as null, an empty string, or the key
     left out entirely, and whether that choice means anything. A client
     that cannot tell "computed as empty" from "never computed" cannot
     render the two cases differently even when the business meaning
     differs. -->

## Date and time format
<!-- The exact format string and time zone, not "ISO 8601" alone. That
     still leaves offset-vs-UTC and fractional-seconds unanswered. -->

## Field naming convention
<!-- camelCase, snake_case, and whether it matches the database or is
     translated at the boundary. -->

## Pagination strategy
<!-- Offset, cursor, or page number. Say which, because the client code
     differs completely. A client written against an offset assumption
     breaks the first time a cursor gets shuffled instead of incremented. -->

## What happens when a caller asks for more than the maximum page size
<!-- Clamped silently, or rejected? A silent clamp that nobody documented
     reads to the caller as "there are only 100 records" when there are
     10,000. The sizes themselves live in code; this is the behaviour. -->

## Whether the response carries a total count
<!-- Clients build "page 3 of 40" UI on this assumption. If there is no
     total count, say so here plainly rather than let a client discover a
     null field in production and guess what it means. -->

## Stability across pages
<!-- Does the page shift if a record is inserted or deleted between calls?
     Offset and cursor strategies answer this differently. Say which
     applies here, not just which strategy is in use. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
