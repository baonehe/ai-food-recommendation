---
name: b-archify
description: Draw an interactive HTML diagram with archify, from a description, pasted Mermaid, or this repository's code
argument-hint: "\"<what to draw>\""
---

# `/b-archify "<what to draw>"`

Hands the request to the `bao-archify` agent. archify is an optional tool. `install.sh` does not install it, and no other command needs it.

## Steps

1. If no request was given, ask what to draw and stop.
2. Dispatch the `bao-archify` agent with the request exactly as given.
3. Relay the agent's report. If it stopped because archify or Node is missing, show the install command it named and stop.
4. On a follow-up in the same session, such as "add authentication", send it to the agent dispatched in step 2 rather than dispatching a new one. That agent still holds the diagram it drew.

## Rules

- Never run archify in the main session. The agent owns every read and write the run makes.
- Never install or update archify.
- Never write inside `.claude/`.
- A Mermaid fence in a Markdown doc stays a fence. This command draws a separate HTML file and never replaces one.

## Output shape

    Diagram: .archify/architecture-request-flow-20261006-142210/request-flow.html
    finalize: passed (validate, deliver, check, browser-check)

    Ask for a change, e.g. "highlight the cache-miss path"
