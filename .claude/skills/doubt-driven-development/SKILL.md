---
name: doubt-driven-development
description: Use before a non-trivial implementation decision stands, such as new branching logic, a boundary crossed, a claim tests can't check, or an irreversible action. Dispatches a fresh-context adversarial reviewer to find what's wrong before it ships, not after.
---

# Doubt-driven development

## Overview

A confident answer is not a correct one. **Core principle:** materialize a reviewer biased to disprove, not approve, before a non-trivial decision stands, while the fix is still cheap.

This is not `requesting-code-review`. That skill reviews a finished diff, once, before merge. This skill runs *during* `/b-implement`, per decision, before the breakdown item is ticked.

## When to use

A decision is non-trivial when any of these hold:

- It introduces or changes branching logic
- It crosses a module or service boundary
- It asserts a property tests can't check (thread safety, ordering, idempotence, a race condition)
- Its blast radius is irreversible (a migration, a public API shape, a production config change)

**Skip it for:** renames, formatting, one-line changes with obvious correctness, and anything `test-driven-development`'s red test already pins down unambiguously.

## The process

1. **CLAIM.** State the decision in 2-3 lines: what it does, why it matters if wrong.

   ```text
   CLAIM: the new cache invalidation runs safely under concurrent writes.
   WHY IT MATTERS: a race here corrupts data and won't show up in a quick test.
   ```

2. **EXTRACT.** Take the smallest reviewable unit: the diff or the function, not the whole file, plus the contract it must satisfy. Strip your own reasoning. Hand over conclusions and the reviewer hands back agreement with them.

3. **DOUBT.** Dispatch a `general-purpose` subagent with this prompt, filled in:

   ```text
   Adversarial review. Find what is wrong with this artifact. Assume the
   author is overconfident. Look for: unstated assumptions, edge cases not
   handled, hidden coupling or shared state, ways the contract could be
   violated, failure modes under unexpected input.

   Do NOT validate or summarize. Find issues, or state explicitly that you
   found none after thorough examination.

   ARTIFACT: <paste the code/diff>
   CONTRACT: <paste the 3-5 sentence requirement it must satisfy>
   ```

   Pass ARTIFACT + CONTRACT only, never the CLAIM. Handing over your conclusion biases the reviewer toward agreeing with it.

4. **RECONCILE.** Classify each finding using `receiving-code-review`'s precedence order: contract misread → valid and actionable → valid trade-off → noise. Re-read the artifact against the finding before classifying; don't rubber-stamp the reviewer and don't dismiss it unread either.

5. **STOP.** Stop when a round returns only trivial or already-considered findings, after 3 rounds (escalate to the user rather than a fourth alone), or the user says ship it.

## Common rationalizations

| Excuse | Reality |
| --- | --- |
| "I'm confident, skip it" | Confidence is exactly when blind spots hide. That's when this catches something. |
| "Spawning a reviewer is expensive" | Cheaper than debugging the same thing after it ships. |
| "I'll catch it at `/b-review`" | `/b-review` runs after the task is done. Course-correction here is still cheap. |
| "The reviewer will just nitpick" | Only if the contract is vague. Tighten the contract, not the prompt. |

## Red flags

- Dispatching a reviewer for a one-line rename or formatting change
- Passing the CLAIM to the reviewer (biases it toward agreement)
- Treating reviewer silence on an issue as proof there is none
- Looping past 3 rounds without escalating to the user
- Rubber-stamping every finding as valid, or dismissing every finding as noise

## Verification

- [ ] The decision was named as a CLAIM before standing
- [ ] The reviewer received ARTIFACT + CONTRACT only, not the CLAIM, framed adversarially
- [ ] Findings were classified against the artifact text, not rubber-stamped
- [ ] A stop condition was met (trivial findings, 3 rounds, or user override)

Adapted from the `doubt-driven-development` skill in addyosmani's agent-skills (MIT License, © 2025 Addy Osmani).
