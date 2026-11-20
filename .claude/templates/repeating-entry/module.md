# Module: {{NAME}}

Created: {{DATE}} · Updated: {{DATE}}

Verified against code: not yet

<!-- kb:unfilled -->

## What it owns
<!-- The one responsibility. If you need "and", consider two modules. A good
     answer is one sentence naming the thing this module is the only place
     that changes; a bad one lists several unrelated jobs, which means the
     next split of this module has already been decided and just not done
     yet. -->

## What it depends on
<!-- One row per module, external service, or shared state this one cannot
     run without. Miss a row and someone removes that dependency thinking
     nothing used it, and this module breaks in a way that points nowhere
     near the actual change.
     Example: billing-worker | queue | reads charge jobs off it
              auth-service | external service | verifies the session token -->

| Name | Kind | Why this module needs it |
| --- | --- | --- |

## What depends on it
<!-- One row per module or service that breaks if this one changes shape.
     The right-hand column is what a future agent reads to decide whether a
     change here is safe to ship without asking; get it wrong and a
     "harmless" refactor takes down something nobody warned the reviewer
     about.
     Example: checkout | calls reserve() synchronously | a slow reserve()
     stalls the whole checkout request, not just this module -->

| Consumer | How it depends on this | What breaks if this changes |
| --- | --- | --- |

## Rules that must not be broken
<!-- The things a newcomer would get wrong on the first try. A good row
     names the rule and the concrete failure, not "be careful here"; a
     vague row is one a code reviewer cannot actually check against.
     Example: never call save() twice in one request | double-charges the
     customer on retry | `OrderService.charge()` | `charge.test.ts` "retries
     once"
     Enforced at: the function that rejects a violation, or `none` when
     only people enforce it. Test: the test that fails when the rule
     breaks, or `none`. Both come from the code, never from memory. -->

| Rule | What breaks if it is ignored | Enforced at | Test |
| --- | --- | --- | --- |

## Where it lives in code
<!-- Entry point file(s). Keep this to a path or two; code moves, so this is
     the first line to go stale and the easiest to fix when it does. -->

## What breaks first when this module is down
<!-- The single symptom an on-call engineer sees before they know the cause:
     which other feature visibly fails, and how fast. A vague answer here
     costs someone fifteen minutes of guessing at 3am; a specific one sends
     them straight to this file. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
