# Task interview

Use these rules for the questions in `/baozi-task` step 4. The interview frontier is the set of open questions whose prerequisites are answered.

## Start

- State a hypothesis of what the user actually wants, and list what is still missing from it. Restate the hypothesis in any round where it changes.
- Before the first round, read any source the user gave, such as a file or ticket. Send a sub-agent to read the code the request touches until it can explain how those parts work today and what the change would touch. While it reads, ask every question that does not depend on the code, such as the required questions below.
- Collect every answer already held by the conversation, a given source, or the project. Show each answer with its source before the questions, and do not ask it again. Ask only the questions still open.
- Never reopen what the user already decided, unless a fact found later contradicts what the decision rests on. Then ask about that decision again, and show the fact.

## Rounds

- Ask as many rounds as the interview needs. Number every question in the interview frontier.
- Each question asks for one decision. Order the questions by how much the answer changes the scope, largest first.
- Attach a recommended answer to each question. Word it so `yes` accepts it. When no source holds a recommended answer and it changes the scope, give its reason on the same line.
- Put every currently answerable question in one message.
- A reply of `yes` accepts every recommended answer in that round. A reply that names some questions changes only those, and the others keep their recommended answer, as Question format in `.claude/rules/autonomy.md` says. Record each correction before the next round.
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

- Continue until the interview frontier is empty.
- The last round is the one where accepting every recommended answer leaves no question open and nothing missing from the hypothesis. The last round also shows the requirement drafted from every recommended answer, and the slug, in the fields `/baozi-task` step 7 lists. This draft is the restatement of the shared understanding. Put it below the questions, with a line saying that a bare `yes` accepts the answers and approves this requirement.
- A bare `yes` to the last round accepts its answers and approves the drafted requirement. `/baozi-task` then writes `requirement.md` from the draft and approves it without a second question.
- A reply that changes any answer keeps the second stop. Record the corrections, rewrite the requirement, and let `/baozi-task` step 8 ask for its approval.

## Precise answers

When an answer relies on a buzzword such as "scalable", "modern", or "the standard way" instead of a specific outcome, ask what it means in this request, and recommend a concrete criterion that `yes` accepts, such as "scalable here means 10,000 requests a minute". Ask an open question only when you cannot propose one.

Adapted from the `brainstorming` skill in obra's superpowers (MIT License, © 2025 Jesse Vincent). Two Start rules come from it: read the code before the first round, and never reopen a decision.

## Related

- [The task command](../skills/baozi-task/SKILL.md)
