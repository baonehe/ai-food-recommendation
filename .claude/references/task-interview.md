# Task interview

Use these rules for the questions in `/baozi-task` step 4.

## Start

- State a hypothesis of what the user actually wants and give a confidence from 0 to 100%. Below about 70%, name what is still missing.
- Read any source the user gave, such as a file or ticket, before the first round.
- Collect every answer already held by the conversation or a given source. Show each answer with its source before the questions, and do not ask it again. Ask only the questions still open.

## Rounds

- Ask as many rounds as the interview needs. Number every open question whose prerequisites are answered.
- Attach a recommended answer to each question. Word it so `yes` accepts it.
- Put every currently answerable question in one message. This rule overrides the one-question rule of `.claude/references/brainstorming/brainstorming.md`.
- A reply of `yes` accepts every recommended answer in that round. Otherwise record each correction before the next round.
- Hold a dependent question until a later round after its prerequisite is answered.
- When a question needs a fact, send a sub-agent to look it up. Keep asking every question that does not depend on that fact, and wait only on the dependent questions.
- When the user puts off a question, record it under Open questions and remove it from the interview frontier.

## Format

Write each round in the shape that `.claude/rules/autonomy.md` defines under Question format. The interview numbers `Q1`, `Q2` from its first round and keeps counting through the last.

## Required questions

- Who asked, and what problem are they actually trying to solve?
- What does "done" look like to them, in a form someone else could check?
- What is deliberately not included?
- Does a deadline or constraint change the approach?

## Domain terms and code claims

- Ask about a word that conflicts with `GLOSSARY.md` in the first round where it has no open prerequisite.
- For a vague or overloaded word, propose one canonical term as a recommended answer that `yes` accepts.
- When the boundary between two concepts is unclear, invent one edge case and ask which concept it belongs to.
- When the user states how the code works, send a sub-agent to check the claim. A contradiction becomes a question. Keep asking questions that do not depend on the check.
- Record each settled term in the answer to its question so `/baozi-task` step 7 preserves it under Questions asked.

## Finish

- Continue until no question remains open in the interview frontier.
- The last round also shows the requirement drafted from every recommended answer, and the slug, in the fields `/baozi-task` step 7 lists. This draft is the restatement of the shared understanding. Put it below the questions, with a line saying that a bare `yes` accepts the answers and approves this requirement.
- A bare `yes` to the last round accepts its answers and approves the drafted requirement. `/baozi-task` then writes `requirement.md` from the draft and approves it without a second question.
- A reply that changes any answer keeps the second stop. Record the corrections, rewrite the requirement, and let `/baozi-task` step 8 ask for its approval.

## Precise answers

If an answer relies on a buzzword such as "scalable", "modern", or "the standard way" instead of a specific outcome, ask: "if you didn't have to justify this to anyone, what would you actually want?"

## Related

- [The task command](../commands/baozi-task.md)
- [Brainstorming](brainstorming/brainstorming.md)
