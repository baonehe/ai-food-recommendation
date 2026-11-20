# {{NAME}}

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

> Write this file only if the endpoint carries a business rule that is not visible from the code or the OpenAPI spec. Plain CRUD does not need one. Cross-endpoint conventions, such as auth schemes, pagination, error codes, and response envelopes, live in `api/common/`; do not repeat them here.

## Business rule this endpoint enforces
<!-- The reason this file exists. A good answer names the rule and the
     request shape that triggers it, e.g. "a cancellation within 24h of
     departure is free; after that it charges a fee computed server-side."
     If this section would be empty, delete the file instead of filling it
     with restated CRUD. -->

## Who beyond the default scheme may call it
<!-- Extra authorization this endpoint applies on top of `api/common/
     authorization.md`, such as an ownership check, a feature flag, or a role that is
     only allowed on this one route. Leave it out only if the default scheme
     is genuinely the whole check; get that wrong and a caller with a
     technically-valid role reaches a resource the business never meant them
     to touch.
     Example: refund-approver | only for orders their own team placed -->

| Who | Extra condition beyond the default scheme |
| --- | --- |

## What else changes when this call succeeds
<!-- Side effects the response body does not show: emails sent, jobs queued,
     other tables written, third-party calls made. Miss a row and a caller
     who retries on a timeout double-sends the email or double-charges the
     third party.
     Example: cancels order | inventory-service | releases the reserved
     stock, async, within seconds -->

| Effect | Where | Sync or async |
| --- | --- | --- |

## Whether this call is safe to retry
<!-- A specific yes/no with the reason: is it naturally idempotent, does it
     require an idempotency key, or does a second call double the effect?
     A caller who assumes "safe to retry" when it is not creates duplicate
     charges or duplicate emails on every network blip. -->

## Gotchas that already caused a bug
<!-- One row per incident. The point of this section is that it already
     happened once; a vague row lets it happen a second time.
     Example: caller omitted the idempotency key | duplicate charge on
     client retry | fixed by rejecting requests without one -->

| Symptom | Root cause | Fix |
| --- | --- | --- |

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
