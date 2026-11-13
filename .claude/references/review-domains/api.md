---
name: api
triggers: /api/ /controllers/ /routes/ /handlers/
knowledge-refs: api/common ARCHITECTURE.md
---

# API

## Blocking 🔴

- Does this change break an existing client by removing a field, renaming a field, narrowing a type, or changing a status code?
- Does the response deviate from the envelope `api/common/conventions.md` points to?
- Is a new error returned with a code missing from the list `api/common/error-codes.md` points to?

## Should fix 🟡

- Does a list endpoint paginate the way `api/common/conventions.md` says?
- Is authorization enforced per `api/common/authorization.md`, not ad hoc in the handler?
- Does the endpoint carry a business rule that is not documented anywhere? If so, name the `/baozi-knowledge api <group> <name>` that would record it.
- Is input re-validated inside internal functions that already received validated, typed data from the boundary?

## Suggestion 🟢

- Is the resource naming consistent with the endpoints around it?
