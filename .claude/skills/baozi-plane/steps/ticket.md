# /baozi-plane ticket "[title]"

Creates one ticket: a parent work item in the configured Plane project that issues are attached to later.

## Steps

1. Take the title from `$ARGUMENTS`. With none, ask for it. Take a description only from what the user said. With none, leave it empty. Never invent scope.
2. Run `workitem search` with the title. When a work item in the project has the same name, report its identifier and ask whether to use it instead. Create nothing until the user answers.
3. Show the project identifier, the title, and the description. Ask once before the first write.
4. On the yes, run `workitem create` with `project_id`, `name`, and the description as `description_html` in `<p>` paragraphs. Set no state, label, cycle, or assignee.
5. Read it back with `workitem retrieve`, and report its identifier, such as `PROJ-12`.

## Rules

- Create the ticket and nothing else.
- End with `→ Next: /baozi-plane link PROJ-12 …` to attach issues to it.
