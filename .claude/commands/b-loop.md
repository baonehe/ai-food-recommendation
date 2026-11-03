---
name: b-loop
description: Interview the user in rounds and write one implementable recurring-workflow spec
argument-hint: "<workflow that repeats>"
disable-model-invocation: true
---

# /b-loop `<workflow that repeats>`

Writes one agreed loop specification to `knowledge-base/loops/<slug>.md`. A loop is a workflow that repeats around an observable checkpoint, then advances or stops.

## Steps

1. Use `$ARGUMENTS` as the workflow to specify. With no argument, ask which repeated workflow the user wants to define. Pick a 2 to 4 word kebab-case slug. If `knowledge-base/loops/<slug>.md` exists, read it and revise that loop instead of creating a duplicate.
2. Read `SCOPE.md`, `GLOSSARY.md`, `ARCHITECTURE.md`, `operations/commands.md`, related decisions, and any source the user named. Read `.claude/references/loop-spec.md` for the vocabulary and required spec shape.
3. Read and follow `.claude/references/task-interview.md` for the whole interview. Ask in rounds and attach a recommended answer to every question. In addition to its required questions, settle the loop's trigger, brief, repeated steps, checkpoint, push right, owner, inputs, outputs, evidence, retry limit, stop conditions, and escalation path. Do not ask for an answer already held by the conversation, a source, or an existing loop spec; show it with its source before the questions.
4. Continue until the interview frontier is empty. Test the answers against the Done section of `loop-spec.md`. When an implementer would still need to choose a command, path, state transition, owner, retry limit, or failure route, ask another round.
5. Restate the complete loop and ask for the final confirmation required by `task-interview.md`. Apply corrections and repeat. Write nothing before that confirmation.
6. Create `knowledge-base/loops/` when needed and write `<slug>.md` in the shape from `loop-spec.md`. Set its status to Agreed and both dates to today. On a revision, preserve still-valid detail and show the changed sections before the confirmation.
7. Print the path, trigger, checkpoint, push-right destination, and the evidence that proves one iteration. End with `→ Next: /b-task "implement loop <slug>"` when code or configuration must be built. When the loop uses only commands that already exist, say it is ready to run and name its trigger.

## Rules

- Only the user invokes this command.
- Write one loop spec per invocation and no task, code, config, or Plane item.
- Do not propose loops the user did not ask to specify.
- A schedule is a trigger only when the spec names its timezone and missed-run behaviour.
- Do not call a loop Agreed while any implementation choice remains open.

## Output shape

    Loop agreed: knowledge-base/loops/review-dependencies.md
    Trigger: every Monday at 09:00 Asia/Ho_Chi_Minh
    Checkpoint: dependency report has no unowned critical finding
    Push right: open one approved upgrade task per accepted finding
    Evidence: reports/dependencies/<date>.md

    → Next: /b-task "implement loop review-dependencies"
