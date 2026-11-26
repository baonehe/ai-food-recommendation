---
tier: week1
---
# Authentication

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Schemes in use
<!-- One row per client type that authenticates differently. A browser
     session and a service-to-service call are rarely the same scheme. Get
     the "where it goes" column wrong (header name, cookie name, exact key)
     and a caller builds a working request that a proxy or gateway still
     rejects, because the check happens before the app code ever sees it.
     Example: web app | session cookie | Set-Cookie: sid, sent back as Cookie: sid=...
              worker service | API key | X-Api-Key header -->

| Client type | Scheme | Where it goes |
| --- | --- | --- |

## Where token lifetime and refresh are configured
<!-- The config that sets how long a token lasts and when it renews, not the
     numbers themselves, which change in that file without anyone opening
     this one.
     Example: Source: `config/auth.ts` -->

Source: ____

## What happens when refresh fails
<!-- Whether the client gets a distinguishable error from "not authenticated
     at all", and what it should do next: re-login, retry once, give up. -->

## Revocation
<!-- What makes a still-valid, unexpired token stop working: logout,
     password change, an admin action. State the delay before it takes
     effect. A cached check that takes five minutes to notice a revoked
     token is a real window, not a rounding error. -->

## What an unauthenticated call returns
<!-- Exact status code and body. Callers depend on this to decide whether to
     retry or redirect to login. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
