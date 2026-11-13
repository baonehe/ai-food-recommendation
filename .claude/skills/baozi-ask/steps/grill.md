# /baozi-ask grill `<topic>`

An on-demand interview about a plan, decision, or piece of writing. It writes no file and creates no task or Plane item.

## Steps

1. Use `$ARGUMENTS` as the topic. If it names a local file, read it. If it names a decision, read the relevant `knowledge-base/decisions/` entries and `GLOSSARY.md` when they exist. With no topic, ask which plan, decision, or writing to examine.
2. Open as "Start" in `.claude/references/task-interview.md` says, and name any contradiction in the source before asking.
3. Ask in rounds under "Rounds" and "Format" in the same file. Where it says to record an answer or a question the user puts off, state it in the chat instead of a file.
4. Finish under "Finish" in `.claude/references/task-interview.md`. Write the restatement in plain words, in the language of the chat, and cover the goal, decisions, unresolved risks, and explicit exclusions.

## Rules

- A round's `yes` never confirms the shared understanding in step 4.
- Keep the topic in the user's words and distinguish facts from your guesses.
