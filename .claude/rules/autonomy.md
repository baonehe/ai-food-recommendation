# Autonomy rule

Created: 2026-10-19 · Updated: 2026-11-06

Before asking the user anything, name the question's class. The class decides whether to ask.

| Class | Examples | Behavior |
| --- | --- | --- |
| Observable fact | Base branch when git can name it, whether a test fails on the base commit | Run the command that answers it and report the answer. Do not ask |
| Reversible execution | Slug, which pattern to mirror, one more fix attempt inside the round limit | Decide alone, log it, and name it in the report |
| Human decision | Requirement, plan, a fact for `knowledge-base/` | Stop and ask, as the command says, in the format below |
| Irreversible or outward | Push, merge, opening an MR, writing to Plane | The `permissions` rules in `settings.local.json` decide. This rule adds no stop |

Log a reversible decision under **Decisions made without asking** in `progress.md` when the task has one, adding the section to an older `progress.md` that lacks it. The autonomy level can turn a plan into reversible execution. `/baozi-task` and `baozi-assistant` say when.

## Question format

Every question to the user, from a command, a skill, or free chat, uses this shape. Write it in the language of the chat.

```markdown
❓ **Q1** - **<question title>**: <question body, which may run to several paragraphs and list choices>

➡️ <recommended answer>

---

❓ **Q2** - **<question title>**: <question body>

➡️ <recommended answer>
```

- Ask every question you can already ask in one message. Number them `Q1`, `Q2` and keep counting across rounds, so a reply such as `Q3: no, use X` names one question.
- Put the recommended answer on its own `➡️` line, worded so `yes` accepts it. A command's "guess" or "best guess" is this line. Add no label such as `Đoán:` or `Guess:`.
- A bare `yes` accepts the ➡️ line of every question in that message. A reply that names a question, such as `Q7: no`, changes only that question, and the others keep their ➡️ line. Never answer one question of a message and leave the rest open after a bare `yes`.
- When the message also shows a drafted requirement, a bare `yes` approves it too, and a reply that changes any answer does not.
- Separate two questions with a `---` line.
- A command that fixes its own question wording or count keeps it. This section sets only the shape.

## Related

- [The task interview rules](../references/task-interview.md)
- [The task command](../commands/baozi-task.md)
