# Role tab

Read this before giving work to an agent that has a slot in `.claude/agents/orca-tabs.yml`: `baozi-conductor` and the seven flow roles. It applies in every session, conducting or not, whether the user asked in words such as "send it to the coder" or a command dispatches the role.

A role whose slot names an open tab gets the work in that tab, never in an Agent tool subagent, unless the task's dispatch is `subagent`.

The plan critique of `/baozi-plan` always uses a fresh `baozi-reviewer` through the Agent tool, even when a reviewer tab is open. A reused tab holds earlier context.

`<checkout>` is the checkout the work runs in: the one `conduct.md` picked while conducting, otherwise `.`. `<task>` is the task the work belongs to. Before its task folder exists, it is the label the calling command names.

## Find the tab

1. Read the task's dispatch switch with `sh .claude/scripts/flow-config.sh <checkout> dispatch <task>`. Before the task folder exists, leave out `<task>`. It reads the `Dispatch:` line of the task's `flow.md`, then `dispatch` in `.claude/flow.yml`.
   - `subagent`. When this session is `baozi-conductor`, which has no Agent tool, stop the task and tell the user to set `Dispatch: tabs` in its `flow.md` or run its commands in a session of its own. Otherwise dispatch the role through the Agent tool as the calling command says, and stop reading.
   - Exit 1. Report its stderr, give the role nothing, and stop.
   - `tabs`. Go on.
2. Print this session's handle with `printf '%s\n' "${ORCA_TERMINAL_HANDLE:-none}"`. `none` means this session is not inside Orca. Dispatch the role through the Agent tool as the calling command says, and stop reading. Claude Code shows a `test` or `[` that exits 1 with no output as a success, so read the printed handle, never the exit code of a test.
3. Run `sh .claude/scripts/orca-tabs.sh prune .`.
4. Run `sh .claude/scripts/orca-tabs.sh tab . <checkout> <role>`.
   - Exit 1. Orca failed. Report its stderr, give the role nothing, and stop.
   - A `<tab-id><TAB><handle>` line. The role's tab is open. When `<handle>` is the handle step 2 printed, this session is the role, so do the work here. Otherwise go to Record the tab.
   - Nothing. The slot is empty, or its tab was closed and the script emptied it. Go to Open a tab.

Never pick a tab by its title.

## Open a tab

Under `tabs`, every session opens the tab without asking, because the dispatch switch already holds the user's choice.

1. Read the role's kind with `sh .claude/scripts/fleet-agent.sh . <role> kind`.
2. Open a tab in the checkout:

   ```bash
   orca terminal create --worktree "path:<checkout>" --title <role> --command "<kind from above> --agent <role> --permission-mode auto" --json
   ```

   `<checkout>` is the checkout's absolute path, such as the one `git rev-parse --show-toplevel` prints, because Orca refuses `path:.`. The title is the role name exactly, such as `baozi-planner` and never `planner`, so the developer can tell the tabs apart. Every role gets its own tab, never a split pane. Keep the handle and the tab id the command returns.
3. Write the tab id into the role's slot with `sh .claude/scripts/orca-tabs.sh set-tab . <checkout> <role> <tab-id>`.

`--agent <role>` loads the role's system prompt, tools, and model. `--permission-mode auto` lets the role run its commands without a permission prompt in each step, and the `deny` rules in `settings.local.json` still apply.

## Record the tab

Read the registry with `sh .claude/scripts/orca-tabs.sh list .` and find the row whose handle is the tab's.

- A row for this task. Keep it.
- No row. Run `sh .claude/scripts/orca-tabs.sh add . <task> <role> <checkout> <branch> <handle> <tab-id>`, where `<branch>` is what `git -C <checkout> branch --show-current` prints.
- A row for another task. Run `sh .claude/scripts/orca-tabs.sh ready . 0 <handle>`. Exit 3 means the role is still working on that task, and the request waits for that tab, never for a subagent. `baozi-conductor` holds this task, as Hold a task in `conduct.md` says, and tries again on its next pass. Any other session tells the user which task holds the tab, then runs `sh .claude/scripts/orca-tabs.sh ready . 120 <handle>` until it exits 0. On exit 1, report its stderr and stop. Once the tab is free, run `sh .claude/scripts/orca-tabs.sh remove . <handle>`, then `add` as above. The tab keeps the other task's context.

`baozi-conductor` now returns to step 4 of Send a step in `conduct.md`. Every other session goes on below.

## Send the work

1. Take the scope snapshot with `sh .claude/scripts/fleet-scope-check.sh snapshot <checkout> <task>`.
2. Send the request in plain language. Name the task, the work, and every limit the calling command sets:

   ```bash
   orca terminal send --terminal <handle> --text "<your request to this role>" --enter --wait-submit 30 --json
   ```

3. Run `sh .claude/scripts/orca-tabs.sh ready . 120 <handle>` until it exits 0. Exit 3 means the role is still working, so run it again. On exit 1, report its stderr and stop.
4. Read the role's output with `orca terminal read --terminal <handle> --limit 120`.
   - The state is `waiting`, `missing`, or any other state but `done`. Relay the role's question to the user. Never answer for the role, even when the answer looks obvious. Send the user's answer unchanged with `orca terminal send`, and go back to step 3.
   - The state is `done`. Run `sh .claude/scripts/fleet-scope-check.sh <checkout> <role> <task>`. A non-zero exit means the role changed something outside its declared scope. Show the user what it printed, and do not report the work as done.
5. Return what the role reported to the calling command. Leave the tab open.

## The conductor's tab

`/baozi-help` gives the request to `baozi-conductor`. Find its tab with `sh .claude/scripts/orca-tabs.sh tab . . baozi-conductor`, the way Find the tab says from its step 2, and skip Open a tab. When it prints nothing, dispatch the conductor as the help command says.

When it prints a handle other than this session's, send the request there with `orca terminal send`, and tell the user that the conductor's tab answers it. Take no scope snapshot and wait for nothing, because the conductor checks each step it runs.

## Related

- [The conduct guide](../skills/baozi-help/conduct.md)
- [The tab registry script](../scripts/orca-tabs.sh)
- [The scope check of a role](../scripts/fleet-scope-check.sh)
- [The autonomy rule](../rules/autonomy.md)
