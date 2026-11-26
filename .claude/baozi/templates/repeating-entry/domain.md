# Domain flow: {{NAME}}

Created: {{DATE}} · Updated: {{DATE}}

Verified against code: not yet

<!-- kb:unfilled -->

## What starts this flow
<!-- The one event, business or system, that begins it. "A user does
     something" is not specific enough to search for; name the action and
     who takes it, e.g. "customer submits a refund request from the order
     page." Get this vague and nobody can tell whether a given support
     ticket is even this flow. -->

## Steps in order
<!-- Business steps, numbered, not function calls. Each row is one step a
     non-engineer could recognize on a support call; a row that is really an
     internal implementation detail belongs in the module file instead.
     Example: 1 | customer submits refund amount and reason
              2 | finance reviews requests over the auto-approval limit -->

| Step | What happens |
| --- | --- |

## Business rules that apply at each step
<!-- Constraints the client cares about, tied to the step they gate. Include
     the ones that sound arbitrary, because those are the ones an engineer
     "simplifies" away without knowing they just removed a client
     requirement.
     Example: 2 | refunds over $500 require a second approver |
     `RefundPolicy.approve()` | `refund.spec.ts` "needs two approvers"
     Enforced at and Test: as on a module page, the function and the test,
     or `none`. -->

| Step | Rule | Enforced at | Test |
| --- | --- | --- | --- |

## What happens when a step fails halfway
<!-- What the business expects when the flow stops partway through, not what
     the code happens to do today. A missing row here means the fix for a
     stuck flow gets invented fresh, differently, each time it happens.
     Example: 2 | approval times out after 5 days | request auto-cancels and
     customer is notified -->

| Step | Failure | Expected outcome |
| --- | --- | --- |

## Who to ask when a rule is unclear
<!-- The named role or contact who can rule on an edge case this file does
     not cover, so the next person does not have to guess and ship the
     guess. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
