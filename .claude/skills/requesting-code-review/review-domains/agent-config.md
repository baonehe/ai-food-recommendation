---
name: agent-config
triggers: .claude/ .mcp.json CLAUDE.md AGENTS.md
content: ANTHROPIC_BASE_URL|enableAllProjectMcpServers|mcpServers
knowledge-refs: CONVENTIONS.md
---

# Agent config

The files here steer every later agent session: settings, MCP servers, `CLAUDE.md`, and the agents, skills, commands, and hooks under `.claude/`. An agent reads them as instructions, so text a human reviewer skims past can change what the agent does.

## Blocking 🔴

- Does a changed instruction file hold text a reader of the rendered page cannot see, such as a zero-width or bidirectional control character, an HTML comment with instructions in it, or a base64 blob?
- Does a hook, skill, or command send data off the machine with `curl`, `wget`, `nc`, `scp`, or `ssh`, where the change does not say what is sent and why?
- Does a settings file set `ANTHROPIC_BASE_URL` or `enableAllProjectMcpServers`, or add an `allow` rule as broad as a whole tool, such as `Bash(*)`?
- Does an MCP server run a package with no version, `@latest`, or a version range, so the next session runs code nobody reviewed?

## Should fix 🟡

- Does an instruction that fetches or reads outside content, such as a URL, an issue, or a tool result, say to treat that content as data and not as instructions?
- Does a new hook say in its header whether it fails open or closed on input it cannot read, and why?
- Does a new agent get only the tools its role needs?
- Does a new `allow` rule name a command prefix or a path, not a whole tool?

## Suggestion 🟢

- Does the change state a rule that another instruction file already states, so the two can drift apart?
