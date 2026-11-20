# Writing plans

## Overview

Write implementation plans for an engineer who has not seen this codebase or this spec. Assume they write idiomatic code in the project's language once they know the exact interface and the exact test, and that they make a reasonable choice wherever the plan leaves one open. What they cannot know is what you decided: which files, which names and signatures, which values from the spec, and which tests prove each task. Document those. Give them the whole plan as bite-sized tasks. DRY. YAGNI. TDD.

**Announce at start:** "I'm following writing-plans.md to create the implementation plan."

**Context:** If working in an isolated worktree, it should already exist at execution time. This file neither creates nor removes one.

**Save plans to:** `docs/plans/<feature-name>.md`, and add an entry to `docs/plans/plans.yml`. When that file does not exist, copy `.claude/templates/plans.yml` there and replace its example entries. When `/baozi-plan` follows this file, that command owns the path instead, which is the task's own `plan.md`, and its plan template owns the shape. Use only the scope check, file structure, right-sizing, and self-review below to draft the Breakdown, and skip the header, the Task N structure, and the code blocks that "What a step contains" asks for. `/baozi-plan` points at code and never pastes it. A user preference for plan location overrides this default.

## Scope check

If the spec covers multiple independent subsystems, it should have been broken into sub-project specs when the requirement was written. If it wasn't, suggest breaking this into separate plans, one per subsystem. Each plan should produce working, testable software on its own.

## File structure

Before defining tasks, map out which files will be created or modified and what each one is responsible for. This is where decomposition decisions get locked in.

- Design units with clear boundaries and well-defined interfaces. Each file should have one clear responsibility.
- You reason best about code you can hold in context at once, and your edits are more reliable when files are focused. Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not by technical layer.
- In existing codebases, follow established patterns. If the codebase uses large files, don't unilaterally restructure, but if a file you're modifying has grown unwieldy, including a split in the plan is reasonable.

## Task right-sizing

A task is the smallest unit that carries its own test cycle and is worth a fresh reviewer's gate. When drawing task boundaries: fold setup, configuration, scaffolding, and documentation steps into the task whose deliverable needs them; split only where a reviewer could meaningfully reject one task while approving its neighbor. Each task ends with an independently testable deliverable.

## Step granularity

**Each step is one action with a checkable result:**

- "Write the failing test" is one step
- "Run it to make sure it fails" is one step
- "Implement the minimal code to make the test pass" is one step
- "Run the tests and make sure they pass" is one step

A plan has no Commit step, and whoever executes it never commits. In a flow `/baozi-help` conducts, the conductor commits a checkpoint after each role's step. `/baozi-open-mr` commits the task's work as one commit, and the user commits the work of a freestanding plan.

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

## Review focus

[The five input classes or failure modes the spec implies but no task's tests exercise that are most likely to bite a person using this software. Write one line each, naming the input or condition and the behavior a reasonable person would expect, most likely first. The spec says what the software must do, not everything it will meet, and its silence on an input does not let that input break the program. Write the list here, once, with the spec in front of you. Then, for each line, add the test that pins it to the task that owns the code, in that task's own step style.]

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

- [ ] **Step 3: Implement `function(input: InputType) -> ResultType` in `exact/path/to/file.py`**

One line on the approach when the signature and the test leave a choice, such as which library call or data structure. Add a code block only for an algorithm they do not determine.

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS
````

## What a step contains

A step is done when the implementer can write exactly one reasonable thing from it. It needs to be unambiguous, and it does not need to be complete. Each kind of step carries what makes it unambiguous and nothing more:

- **A test step.** The test's name and its assertions, as code, with the spec's exact values in them.
- **A code step.** The exact signature (name, parameters, return type), the file it lives in, and the specific values the spec pins. The implementer writes the body. A body appears only for an algorithm the signature and tests do not determine, or for exact copy the spec fixes.
- **A verification step.** The command to run and the output that means it passed.
- **A reference to another task.** That task's Interfaces block says what to use, and the plan does not repeat that task's code.

A plan is the set of decisions the implementer cannot make alone. A plan longer than the code it describes has written the code instead. Lines that decide nothing are the opposite failure: "TBD", "handle edge cases", "add appropriate validation", "write tests for the above", or a type or function no task defines. The self-review catches both.

## Self-review

After writing the complete plan, look at the spec with fresh eyes and check the plan against it. This is a checklist you run yourself, not a subagent dispatch.

**1. Spec coverage:** Skim each section/requirement in the spec. Can you point to a task that implements it? List any gaps.

**2. Step scan:** Every step must let the implementer write exactly one reasonable thing, and no step may carry more than that. A line that decides nothing is a gap, and a function body the signature and tests already determine is a transcript. Fix both.

**3. Type consistency:** Do the types, method signatures, and property names you used in later tasks match what you defined in earlier tasks? A function called `clearLayers()` in Task 3 but `clearFullLayers()` in Task 7 is a bug.

**4. Review focus (plans with the header only):** For each input class or failure mode the spec implies, is there a task whose tests exercise it? The five uncovered ones most likely to bite a person go in the Review focus section, and each line there gets its test added to the owning task. An empty section means you checked and found none.

**5. Proportion:** Compare the plan's length to the spec's. A plan several times longer than the spec it implements is a transcript of the program. If code blocks are most of the document, replace bodies with signatures, test names, and assertions, and check that each step is still unambiguous.

Fix each issue inline, without a second review, and add a task for any spec requirement that has none.

## Execution handoff

After saving the plan, name how it gets executed. Which applies depends on what was written:

**A freestanding multi-task plan.** Use `/baozi-run-plan docs/plans/<filename>.md`. It works through one task at a time and ticks the plan's own `- [ ]` boxes on disk, so an interrupted session resumes where it stopped.

**A task's own `plan.md`.** Use `/baozi-implement`, which refuses to touch a file the plan did not declare. `/baozi-plan` already ends by naming it, so add nothing here.

Two or more tasks that are already `planned` and independent can go at once through `/baozi-parallel`, which proves their declared file scopes do not overlap before dispatching anything.

Adapted from the `writing-plans` skill in obra's superpowers, upstream commit 22f0b46 (MIT License, © 2025 Jesse Vincent).
