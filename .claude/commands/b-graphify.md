---
name: b-graphify
description: Map code and docs into a knowledge graph with graphify, or query a graph already built
argument-hint: "[path | query \"...\" | path \"A\" \"B\" | explain \"X\"] [flags]"
---

# /b-graphify [path | query "..." | path "A" "B" | explain "X"] [flags]

Hands the request to the `bao-graphify` agent. graphify is an optional tool. `install.sh` does not install it, and no other command needs it.

## Steps

1. Dispatch the `bao-graphify` agent with the arguments exactly as given: `$ARGUMENTS`. With no arguments, the request is "build the graph for the current directory".
2. Relay the agent's report. If it stopped because graphify is not installed, show the install commands it named and stop.
3. On a follow-up in the same session, send it to the agent dispatched in step 1 rather than dispatching a new one. That agent still holds the graph it built.

## Rules

- Never run graphify in the main session. The agent owns every read and write the run makes.
- Never install graphify, and never run any `graphify ... install` command.
- Never write inside `.claude/`.

## Output shape

    Graph: graphify-out/ (412 nodes, 1,083 edges, 14 communities)
    Report: graphify-out/GRAPH_REPORT.md

    Ask a follow-up, e.g. /b-graphify query "how does auth reach the database"
