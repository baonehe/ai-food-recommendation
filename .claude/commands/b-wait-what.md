---
name: b-wait-what
description: Explain the last reply again in plain Vietnamese
argument-hint: "[what was confusing]"
disable-model-invocation: true
---

# /b-wait-what [what was confusing]

Explain the last assistant reply again, using the project's words and one missing fact.

## Steps

1. Read the last assistant reply and `$ARGUMENTS`, if given. Read `knowledge-base/GLOSSARY.md` when it exists. Identify the single missing fact or assumption that made the reply hard to follow.
2. Rewrite the answer in plain Vietnamese. Use a term from `GLOSSARY.md` when it has the project's specific meaning; define any needed technical word in place. State the missing fact explicitly before the consequence it explains.
3. Keep the same factual claim and next action. If the prior reply was wrong, correct it and say what changed. If a necessary fact is still unknown, say exactly which fact and avoid guessing.

## Rules

- Write nothing and start no task.
- Do not repeat the same jargon or merely shorten the previous reply.
