---
name: correctness
triggers: always
knowledge-refs: domain CONVENTIONS.md TESTING.md
---

# Correctness

## Blocking 🔴

- Any business rule in `domain/` contradicted by this change?
- Is an error swallowed, meaning caught and neither handled nor re-raised?
- Any path where a failure leaves data half-written?
- Is a resource (file handle, connection, lock) opened without a matching close on every exit path, including the error paths?
- Does a new branch of logic have no test at all?
- Is this a bugfix with no regression test, one that would have failed on the old code and passes on the new?
- Can two requests interleave between a check and the write that depends on it (check-then-act), so a duplicate submit creates two records or spends past a limit?
- Is a call retried, by this code, a queue, or the client, with no idempotency key or unique constraint to make the second attempt harmless?
- Does the change alter a fact a knowledge-base page records, such as a rule, a limit, or what a field means, with no update to that page and no entry under Discoveries in `progress.md`?
- Does a test change weaken an assertion, or add a retry, a sleep, or a skip, so a failing test passes without the code changing?
- Would an added or changed test still pass if every function it imports returned undefined? Then it observes no behaviour and cannot fail for a defect. Typical shapes are an assertion of only "not null", "was called", or "did not throw", an expected value computed by the code under test, a restated constant, or an assertion on the test's own fixture. It needs a call with one concrete input and the literal result, or it goes. A check of a relation across table rows stays.

## Should fix 🟡

- Are the edge cases covered: empty, one, many, maximum?
- Is a null or undefined case handled by accident rather than intent?
- Is input validated where it enters the system (a route, a handler, a message consumer, a file read), or trusted because a caller is assumed to have checked it?
- Does date or time code rely on the server's implicit time zone or locale instead of naming one, for example by storing UTC and converting only for display?

## Suggestion 🟢

- Would a named constant make an unexplained literal readable?
- Is there a simpler shape with the same behaviour?
