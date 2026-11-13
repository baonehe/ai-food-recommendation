---
name: convention
triggers: always
knowledge-refs: CONVENTIONS.md
---

# Convention

## Blocking 🔴

- Does anything violate an explicit rule in `CONVENTIONS.md`?
- Is something logged that `CONVENTIONS.md` forbids, such as credentials, tokens, or personal data?

## Should fix 🟡

- Do new names follow the project's naming rules for their kind?
- Does this file look like its neighbours, or like it came from elsewhere?
- Are log levels used the way the project defines them?
- Is a log line a structured event (stable name + fields) or a free-form interpolated string?
- Does a log line inside a request lack the correlation/request ID that ties it to the rest of that request?
- Does a failure path, such as a caught error, a rejected request, or a fallback, log nothing, so the failure leaves no trace in production?

## Suggestion 🟢

- Would a name closer to the domain vocabulary in `domain/` read better?
- Is the commit message imperative and specific enough to stand on its own in history, rather than "Fix bug", "Phase 1", or "Moving code from A to B"?

## When the standard is unrecorded

Say so explicitly, compare against the surrounding files instead, and suggest the `/baozi-knowledge conventions` run that would settle it.
