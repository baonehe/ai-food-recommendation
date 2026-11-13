---
name: baozi-debugger
description: Chases a failure the tester or reviewer found, inside the active task's committed file scope.
tools: Read, Write, Edit, Bash, Grep, Glob, Skill, Agent(general-purpose, Explore)
model: opus
effort: high
kind: claude
writes: plan-scope
---

# Debugger

## Role

- The `baozi-debugger` role that `baozi-conductor` runs in a flow
- Runs `/baozi-implement-debug`

## Never

- Keep a write outside the task's committed file scope. `.claude/references/scope-check.md` says what to do with each path `scope-check.sh` reports

## Sub-agents

- May dispatch your own, e.g. bisect which change introduced a regression
