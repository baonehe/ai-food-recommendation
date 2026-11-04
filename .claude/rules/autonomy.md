# Autonomy rule

Created: 2026-10-19 · Updated: 2026-10-29

Every question a command asks has a class. The class decides whether to ask.

| Class | Examples | Behavior |
| --- | --- | --- |
| Observable fact | Base branch when git can name it, whether a test fails on the base commit | Run the command that answers it. Do not ask |
| Reversible execution | Slug, which pattern to mirror, one more fix attempt inside the round limit | Decide, log it, report it |
| Human decision | Requirement, plan, a fact for `knowledge-base/` | Stop and ask, as the command says |
| Irreversible or outward | Push, merge, opening an MR, writing to Plane | The `permissions` rules in `settings.local.json` decide. This rule adds no stop |

At the trusted level, a trivial or small plan is reversible execution, and `/b-task` says how. At the continuous level, a requirement and a plan of a task that an approved map links are reversible execution too, and `bao-assistant` says how.

## Steps

1. Before a question, name its class.
2. Answer an observable fact by running the command, and report the answer.
3. Take a reversible execution decision alone. Log it in `progress.md` under **Decisions made without asking** when the task has one, and name it in the report.
4. Ask a human decision the way the command says, in the format below.

## Question format

Every question to the user, from any command, skill, or free chat, uses this shape. Write the title, the body, and the recommended answer in the language of the chat.

```markdown
❓ **Q1** - **<question title>**: <question body, which may run to several paragraphs and list choices>

➡️ <recommended answer>

---

❓ **Q2** - **<question title>**: <question body>

➡️ <recommended answer>
```

- Ask every currently answerable question in one message. Number them `Q1`, `Q2` and keep counting across rounds, so a reply such as `Q3: no, use X` names one question.
- Put the recommended answer on its own `➡️` line, worded so `yes` accepts it. A command that asks for a "guess" or a "best guess" means this line. Add no label such as `Đoán:` or `Guess:`.
- Separate two questions with a `---` line. A single question has no separator.
- A command that fixes its own question wording or count keeps that wording and count. This section sets only the shape.

## Related

- [The task interview rules](../references/task-interview.md)
- [The task command](../commands/b-task.md)
