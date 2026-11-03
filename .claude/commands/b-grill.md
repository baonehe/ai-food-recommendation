---
name: b-grill
description: Interview me about a plan, decision, or writing until our understanding matches
argument-hint: "<topic>"
disable-model-invocation: true
---

# /b-grill `<topic>`

An on-demand interview about a plan, decision, or piece of writing. It writes no file and creates no task.

## Steps

1. Use `$ARGUMENTS` as the topic. If it names a local file, read it. If it names a decision, read the relevant `knowledge-base/decisions/` entries and `GLOSSARY.md` when they exist. With no topic, ask which plan, decision, or writing to examine.
2. Restate the intended outcome and your confidence from 0 to 100 percent. Name any contradiction in the source before asking.
3. Ask in rounds, using `/b-task` step 4's rules: number every currently answerable open question in one message; attach a concrete guess to each so `yes` accepts every guess in that round. Record answers already present in the conversation with their source. Hold dependent questions until the prerequisite is answered in the next round. Keep asking until no question remains open.
4. Restate the shared understanding in plain Vietnamese: goal, decisions, unresolved risks, and explicit exclusions. Ask the user to confirm that this is their understanding. Apply corrections and repeat this step until the user confirms.

## Rules

- Do not create or change any file, task, or Plane item.
- Treat a `yes` as acceptance of the current round's guesses only. The final shared-understanding confirmation is separate.
- Keep the topic in the user's words and distinguish facts from your guesses.
