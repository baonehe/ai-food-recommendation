---
name: writing-plans
description: Use when you have a spec or requirements for a multi-step task, before touching code
---

# Writing plans

## Overview

Write comprehensive implementation plans assuming the engineer has zero context for our codebase and questionable taste. Document everything they need to know: which files to touch for each task, code, testing, docs they might need to check, how to test it. Give them the whole plan as bite-sized tasks. DRY. YAGNI. TDD. Frequent commits.

Assume they are a skilled developer, but know almost nothing about our toolset or problem domain. Assume they don't know good test design very well.

**Announce at start:** "I'm using the writing-plans skill to create the implementation plan."

**Context:** If working in an isolated worktree, it should already exist at execution time. This skill neither creates nor removes one.

**Save plans to:** `docs/plans/<feature-name>.md`, and add an entry to `docs/plans/plans.yml`. When `/b-plan` invoked this skill, that command owns the path instead, which is the task's own `plan.md`.

- (User preferences for plan location override this default)

## Scope check

If the spec covers multiple independent subsystems, it should have been broken into sub-project specs during brainstorming. If it wasn't, suggest breaking this into separate plans, one per subsystem. Each plan should produce working, testable software on its own.

## File structure

Before defining tasks, map out which files will be created or modified and what each one is responsible for. This is where decomposition decisions get locked in.

- Design units with clear boundaries and well-defined interfaces. Each file should have one clear responsibility.
- You reason best about code you can hold in context at once, and your edits are more reliable when files are focused. Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not by technical layer.
- In existing codebases, follow established patterns. If the codebase uses large files, don't unilaterally restructure, but if a file you're modifying has grown unwieldy, including a split in the plan is reasonable.

This structure informs the task decomposition. Each task should produce self-contained changes that make sense independently.

## Task right-sizing

A task is the smallest unit that carries its own test cycle and is worth a fresh reviewer's gate. When drawing task boundaries: fold setup, configuration, scaffolding, and documentation steps into the task whose deliverable needs them; split only where a reviewer could meaningfully reject one task while approving its neighbor. Each task ends with an independently testable deliverable.

## Bite-sized task granularity

**Each step is one action (2-5 minutes):**

- "Write the failing test" is one step
- "Run it to make sure it fails" is one step
- "Implement the minimal code to make the test pass" is one step
- "Run the tests and make sure they pass" is one step
- "Commit" is one step

## Plan document header

**Every plan MUST start with this header:**

```markdown
# [Feature name] implementation plan

> **For agentic workers:** Read this plan in full and raise any concerns before starting, then work through it task-by-task, in order, following each task's steps exactly. Checkboxes (`- [ ]`) track progress on disk so it survives an interrupted session. Run every stated verification; never skip one. Stop and ask, rather than guess, when blocked, an instruction is unclear, or a finding conflicts with what the plan's text mandates. Treat the plan as done only once its Checkpoint's full test run is green.

**Goal:** [One sentence describing what this builds]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

**Spec:** [path to the spec/design doc this plan implements. The plan argues from the spec, so the spec travels with it; executors read both]

## Global constraints

[The spec's project-wide requirements: version floors, dependency limits, naming and copy rules, platform requirements. Write one line each, with exact values copied verbatim from the spec. Every task's requirements implicitly include this section.]

---
```

## Task structure

````markdown
## Task N: [Component name]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks, with exact signatures]
- Produces: [what later tasks rely on, with exact function names, parameter and return types. A task's implementer sees only their own task; this block is how they learn the names and types neighboring tasks use.]

- [ ] **Step 1: Write the failing test**

```python
def test_specific_behavior():
    result = function(input)
    assert result == expected
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest tests/path/test.py::test_name -v`
Expected: FAIL with "function not defined"

- [ ] **Step 3: Write minimal implementation**

```python
def function(input):
    return expected
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add tests/path/test.py src/path/file.py
git commit -m "feat: add specific feature"
```
````

## No placeholders

Every step must contain the actual content an engineer needs. These are **plan failures**. Never write them:

- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases"
- "Write tests for the above" (without actual test code)
- "Similar to Task N" (repeat the code, because the engineer may be reading tasks out of order)
- Steps that describe what to do without showing how (code blocks required for code steps)
- References to types, functions, or methods not defined in any task

## Self-review

After writing the complete plan, look at the spec with fresh eyes and check the plan against it. This is a checklist you run yourself, not a subagent dispatch.

**1. Spec coverage:** Skim each section/requirement in the spec. Can you point to a task that implements it? List any gaps.

**2. Placeholder scan:** Search your plan for red flags, meaning any of the patterns from the "No placeholders" section above. Fix them.

**3. Type consistency:** Do the types, method signatures, and property names you used in later tasks match what you defined in earlier tasks? A function called `clearLayers()` in Task 3 but `clearFullLayers()` in Task 7 is a bug.

If you find issues, fix them inline. No need to re-review. Just fix and move on. If you find a spec requirement with no task, add the task.

## Execution handoff

After saving the plan, name how it gets executed. Which applies depends on what was written:

**A freestanding multi-task plan.** Use `/b-implement-plan docs/plans/<filename>.md`. It works through one task at a time and ticks the plan's own `- [ ]` boxes on disk, so an interrupted session resumes where it stopped.

**A task's own `plan.md`.** Use `/b-implement`, which refuses to touch a file the plan did not declare. `/b-plan` already ends by naming it, so add nothing here.

Two or more tasks that are already `planned` and independent can go at once through `/b-parallel`, which proves their declared file scopes do not overlap before dispatching anything.

Adapted from the `writing-plans` skill in obra's superpowers, upstream commit 44c9b2d (MIT License, © 2025 Jesse Vincent).
