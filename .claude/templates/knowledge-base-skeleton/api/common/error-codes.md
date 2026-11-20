---
tier: week1
---
# Error codes

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Where the code list itself lives
<!-- The file that defines every application error code and the HTTP status
     it rides on. This page never repeats the list: a code added in a PR is
     missing from a copy here until someone remembers, and a client team
     reading the copy renders nothing for it.
     Example: Source: `src/errors/codes.ts` -->

Source: ____

## What a client does with a code it does not recognise
<!-- The rule for the code nobody told the client team about: show a generic
     message, retry, log out. A client with no rule here throws on the first
     code added after it shipped. -->

## How a new code is added
<!-- Who has to agree, and whether clients must be told before it ships. -->

## Whether a code is ever removed or reused
<!-- A client that hard-codes a switch on these codes breaks silently if a
     retired code gets reassigned to a different meaning later. -->

## Where the client-facing list is documented
<!-- Whether this file is the source of truth for external integrators too,
     or whether they read a separate published list that can drift from it. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
