---
tier: week1
---
# Authorization

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Roles
<!-- Each role and what it is allowed to do, in business terms, not the
     name of a permission constant. "Can approve" is checkable against a
     support ticket; "has APPROVE_FLAG" is not.
     Example: reviewer | approve or reject a submission | cannot edit its content -->

| Role | Allowed to do | Not allowed to do |
| --- | --- | --- |

## Ownership checks beyond role
<!-- Where a role alone is not enough: an editor who may edit their own
     posts but not someone else's. Skip this section only if every role
     really does see the whole resource. Get it wrong and a user pulls
     another tenant's record with a role check that technically passed.
     Example: editor | /posts/:id | only if posts.author_id == caller.id -->

| Resource | Role required | Extra check |
| --- | --- | --- |

## Where permissions are checked
<!-- The middleware, decorator, or module every endpoint goes through, so a
     new endpoint does not silently skip it.
     Example: Source: `src/http/middleware/authorize.ts` -->

Source: ____

## What a forbidden call returns
<!-- Exact status code and body. -->

## Whether existence leaks through the error
<!-- Does a forbidden call on a resource that does not exist return the same
     response as one that exists but is off-limits? If not, an attacker can
     enumerate real IDs by watching which ones return a different error. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
