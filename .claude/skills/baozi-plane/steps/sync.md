# /baozi-plane sync [task-name]

Copies one task into one Plane work item when the user asks, never by hand. The task folder stays the source. A task started from a Plane bug by `/baozi-plane intake` has a `target` row, and the copy goes into that bug as comments, leaving the bug's description alone. Read `.claude/skills/baozi-plane/mcp.md` first. It lists which `plane` tools work on the community edition, its rules for every Plane write, and how to write the HTML.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the name `sh .claude/scripts/task-list.sh . --newest-not learned` prints. When it exits 1, there is nothing to copy. Say so and point at `/baozi-task`.
2. Go on only when step 1 of `/baozi-plane` passed its setup check.
3. Run `sh .claude/scripts/plane-task-facts.sh . <task>`. If it fails, print its output verbatim and **stop**. Every step below works from its rows: `plane_state`, `external_id`, `kind`, `target`, and one `artifact` row per file. When `target` is not `-`, its prefix must equal `sh .claude/scripts/plane-config.sh . project`, or **stop** and write nothing. A `plane_state` of `-` means the user owns the state from In Progress on, so this command never sets or changes it.
4. Read from Plane and write nothing yet.
   - `project list` gives the project whose `identifier` equals the config's `project`. When `plane_state` is not `-`, `state list` gives the UUID of the state it names. If either is missing, stop and create neither.
   - With `target` `-`, `workitem list` with `fields=id,name,external_id,external_source`, following `next_cursor`, gives the work item whose `external_source` is what `sh .claude/scripts/plane-config.sh . source` prints, or `baoos` when it prints `baozi`, and whose `external_id` is the task. Before 5.0.0 the default source was `baoos`, so a work item synced then still carries it.
   - With a `target`, `workitem retrieve_by_identifier` gives the work item. If it is missing, stop and create nothing.
   - When a work item exists, `workitem_comment list` gives its comments, each with its `external_id`.
5. Decide each artifact. With `target` `-`, `requirement.md` is the description of the work item. A `quick`, `investigation`, or `prototype` task writes no `requirement.md`, so its `summary.md` is the description and is not also a comment. Preserve the requirement's `Blocked by:` line as plain text, including every task name; do not create a Plane relation. With a `target`, the description is the reporter's and stays as it is, so `requirement.md` is a comment like every other file. Each comment has `external_id` `<task>/<file>`. Render each file as **Rendering** below says. Each rendered body ends with `<p><em>baozi-sync <file> cksum <cksum and bytes from its artifact row></em></p>`.
   - **Unchanged** when the existing description or comment ends with that same footer, or with the same footer with `baoos-sync` in place of `baozi-sync`, which a sync before 5.0.0 wrote.
   - **Changed** when it ends with a footer that differs.
   - **New** when no comment carries the `external_id`. With no work item yet, every artifact is new.
6. Print the report before the first write: the project identifier, the work item title, `plane_state`, and how many artifacts are new, changed, and unchanged. With a `target`, also print its identifier and that its description stays as it is. Do not ask when the user asked for this sync in their own words, or when the yes of `/baozi-split-plan`, `/baozi-plane plan`, or `/baozi-plane backlog` named this task, because that request or yes is the approval. Otherwise ask once after the report and before the first write. `/baozi-split-plan` runs these steps for each child after its own approval and prints the same report. When nothing is new or changed and the state needs no change, say so and stop. The state needs no change when `plane_state` is `-` or the work item already has it.
7. Write in this order.
   - With a `target`, never create a work item and never update its description. Update its state when `plane_state` is not `-` and differs from it, then write the comments below.
   - Create the work item when it was not found. Use the task folder name as `name`, the rendered description artifact as `description_html`, the state unless `plane_state` is `-`, `external_source`, `external_id`, and the label named like `kind` when `label list` has one. Create no label.
   - Otherwise `workitem update` the description when it changed and the state when `plane_state` is not `-` and differs from it.
   - Then, in lifecycle order, `workitem_comment create` for each new artifact, with `external_source` and `external_id`, and `workitem_comment update` for each changed one. A comment starts with a line naming the file and the command from its artifact row.
8. If a create fails or times out, read again before anything else. The work item or comment may exist even though the call failed. Retry once at most, and only when the read still finds nothing.
9. Read back with `workitem retrieve` and `workitem_comment list`, and check that every artifact's footer equals its checksum. Report what differs, then name each work item and comment written, so the user can check them in Plane: the work item identifier and whether it was created or updated, and each comment by its `external_id` and whether it was created or updated.

## Mapping

| Baozi artifact | Plane |
| --- | --- |
| `requirement.md` | The description of the work item. With a `target`, one comment on the bug instead |
| `plan.md`, `progress.md`, `test-report.md`, `review.md`, `summary.md`, `lesson-learned.md` | One comment each, in that order |

`plane-task-facts.sh` maps the task state from `task-list.sh` onto the project's default states, which the `plane-state-*` keys of `.claude/switches.yml` may rename, and prints it as `plane_state`. From `implementing` to `shipped` it prints `-`, and the user moves the work item.

## Rendering

Keep what the template defines:

- Headings and their order come from `.claude/templates/task-lifecycle/`.
- The callout `> [!SUCCESS] Agreed` becomes a bold `SUCCESS · Agreed` line, followed by the `Created` and `Updated` line.
- A guidance comment in the template is invisible once rendered. Leave it out of a filled artifact. Show it as an italic quote only when the user asks to see the blank template.
- A section the template leaves empty on purpose, such as `Failures` on a passing report, stays as an empty heading.
- A value a command fills in, such as `{{START}}`, is copied from the artifact. Never invent it.

## Rules

- One way. The Plane copy goes stale when a task file changes. Never read Plane text back into the task files.
- Keep no stored state. The `external_id` of the work item and each comment gives identity, and the footer checksum detects a change.
- One work item per task, the bug when the task has a `target`. A rerun finds it by `external_id` and never creates a second one.
- Never delete a work item, comment, label, or state. A changed artifact is updated in place.
- Post only the files `plane-task-facts.sh` lists.

## Output shape

    Task: 2026-10-16-audit-log-retention, project AIPER, state In Progress
    Work item: AIPER-10 (created)
    Artifacts: 3 new, 1 changed, 2 unchanged
    Comments written: 2026-10-16-audit-log-retention/plan.md (created), 2026-10-16-audit-log-retention/summary.md (updated)
