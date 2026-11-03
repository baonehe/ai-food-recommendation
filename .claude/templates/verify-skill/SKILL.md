---
name: verify-{{APP}}
description: {{DESCRIPTION}}
---

# Verify {{APP}}

<!-- One paragraph for an agent that reads this cold, in the middle of a task
     and without having seen the app. Say what the app is, which surface a
     user touches, and what this skill proves. Replace every {{...}} before
     the skill ships. The description above names the app, the surface, and
     when to reach for the skill, because a skill without both never
     registers or never gets chosen. -->

## Launch
<!-- The exact command that starts the app for verification, and how to tell
     it is ready: a log line, a port that answers, a prompt. Prefer the
     repo's own documented start command, and give the ports, env vars, seed
     data, and auth it needs. Include the teardown.
     A short-lived CLI or TUI has no server to keep alive. For those, launch
     means building the binary or installing dependencies once, then
     starting each drive in its own isolated PTY or tmux session. -->

## Doctor
<!-- One read-only check that answers "is this instance worth driving?":
     process up, right version or build, port owned by us, auth valid. An
     agent runs it first, and again whenever anything looks off. It never
     changes state. -->

## Drive
<!-- The recipe for driving the app, with this repo's real selectors and
     commands, not examples. Use the repo's own harness first (a Playwright
     or Cypress spec, an expect script, a curl-able endpoint, a debug port).
     Fall back to browser/CDP for web and Electron, a tmux/PTY harness for
     CLI and TUI, and plain HTTP for services. Prefer stable handles (ARIA
     labels, data attributes, prompt strings, route paths) over coordinates
     and tab order.
     Point to `knowledge-base/features/` for the per-feature recipes, one
     file per feature, instead of copying them here. -->

## Evidence
<!-- What to capture as proof, and where it goes. State these standards in
     the skill:
     - Exercise the real user path, not an internal setter or a test-only
       endpoint.
     - Capture the action and the resulting state, not only the final
       screen.
     - Verify side effects alongside what is visible: files written, rows
       inserted, messages sent.
     - Use a mock only where a production boundary already isolates the
       external system.
     - When the safe path is a dry run or test mode, observe what it skips
       (files, network, git refs) instead of trusting its name. Some dry
       runs still touch the network or open a browser.
     Name the folder the evidence is written to. It must survive Cleanup. -->

## Cleanup
<!-- How to tear down what the run created. Kill what this run started,
     never a process by name. Remove instances and scratch state, never the
     evidence: proof artifacts stay in the location named under Evidence.
     Run it after every failed attempt too, so a broken run does not strand
     processes and ports. -->

## Helpers
<!-- Every script this skill ships is executable, and its invocation is
     shown here with a real example. A helper the reader has to
     reverse-engineer is not a helper. Write "None." when the skill ships
     no script. -->
