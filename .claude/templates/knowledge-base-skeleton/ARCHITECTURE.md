---
tier: required
---
# Architecture

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## How the parts connect
<!-- One picture of the layers, the services around them, and which calls
     which. Every box is a row in a table below, and an arrow is a call, so
     draw names and arrows only. The picture shrinks to the page width, and
     small print in a box becomes unreadable.
     Save it as knowledge-base/diagrams/architecture.svg, exported from
     archify in the light theme, and keep the archify JSON beside it so the
     picture can be redrawn when the system changes. Without archify, a
     Mermaid diagram in a fenced block is the stand-in until someone draws it.
     Example: ![Architecture](diagrams/architecture.svg)
              One line under it naming the JSON file it was drawn from. -->

## The layers, top to bottom
<!-- One row per layer, in the order a request meets them. "Where it lives"
     turns this into a map: without it, a new hire finds the wrong file first
     and edits the wrong layer.
     Example: http | turns a request into a command | src/http/
              domain | the business rule, no I/O | src/domain/ -->

| Layer | Responsible for | Where it lives in the repo |
| --- | --- | --- |

## Boundaries that must never be crossed, and where one already is
<!-- The rules a reviewer would reject a PR over, specific enough to check by
     reading a diff. The last column is the exception granted on purpose:
     leave it blank and the next person "fixes" it as a bug.
     Example: domain must not import src/http/ | keeps rules testable without
              a server | src/domain/pricing.ts reads a flag directly until the
              flag service exists -->

| Boundary | Why it exists | Existing exception, and why |
| --- | --- | --- |

## The layer nothing may bypass
<!-- The one layer every path must pass through, such as the ORM, the gateway, or the
     auth middleware. If there is none, say so plainly. A shortcut past it
     drops whatever guarantee it gave, with no error to show it. -->

## What has already been verified by the time your code runs
<!-- Every guarantee downstream code may assume without re-checking. Miss one
     and someone re-validates it defensively; list one that is not true and
     someone trusts a check that never ran.
     Example: request has a user | auth middleware, before the router -->

| Already verified | Checked by |
| --- | --- |

## Systems whose outage becomes our incident
<!-- Anything our code calls that someone else changes without asking us.
     Miss a row and the first sign this system exists is the outage it caused.
     Example: payment-api | Finance team | queue the charge and retry for an
              hour, then alert -->

| Name | Owner | What we do when it is down |
| --- | --- | --- |

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
