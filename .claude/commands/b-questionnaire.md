---
name: b-questionnaire
description: Draft a sendable questionnaire from a task's unresolved questions
argument-hint: "<task>"
disable-model-invocation: true
---

# /b-questionnaire `<task>`

Writes `questionnaire.md` in the named task folder so a person outside the build can answer the remaining questions.

## Steps

1. Resolve `$ARGUMENTS` under `knowledge-base/tasks/`. With no task or more than one match, list the task names and ask which one. Read its `requirement.md`; stop if it is absent.
2. Read the task's `## Open questions`, every `<!-- unknown: ... -->` marker under `knowledge-base/`, and rows in `knowledge-base/GLOSSARY.md` that call for confirmation. Collect only questions relevant to this task. Deduplicate them, retaining a pointer to each source.
3. Infer who would know each answer from its source and domain. Use a named person or team when the task names one; otherwise use `Project owner` and make the missing owner visible. Sort each person's questions by effect on the acceptance criteria and plan, most important first.
4. In one exchange, ask only who should receive the questionnaire, their role and relationship to the project, what they already know, and the answer deadline. Use any answer already given in the conversation. Set the tone and the amount of context from this profile. Do not ask the unresolved product questions yourself.
5. Write `<task-folder>/questionnaire.md` with a Draft callout, recipient, deadline, and a note that partial answers are welcome. Open with `## Context`, drawn from **What this actually means** in `requirement.md` and trimmed to what this recipient needs. Put no internal path, secret, token, password, or personal data in it. Then add one `## <person or team>` section per owner. Number each question within its section. For each, include `Why it matters:`, `Source:`, and an empty `Answer:` stub. End with `## Anything else` and one open prompt. If no questions remain, say so and do not create an empty questionnaire.
6. Print the path and the count of questions by owner. The user can send the file as it stands.

## Rules

- Never invent an answer or expose secrets copied from a knowledge-base page.
- Write only the questionnaire in the task folder. Do not update the requirement, plan, knowledge base, or Plane.
