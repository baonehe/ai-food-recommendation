---
name: batch-store
event: file
action: block
pattern: /\.baoos/batches/
---
# batch-store

This writes a /b-batch record by hand. The batch scripts own those records, and a session that edits one could widen its own authorization or clear its own block.

Use the script that owns the change:

- `sh .claude/scripts/batch-store.sh set <batch-dir> <record> <key=value>` for a setting
- `sh .claude/scripts/batch-store.sh revoke <batch-dir> <task>` to narrow the authorization
- `sh .claude/scripts/batch-store.sh ask . "<question>"` from a batch worktree to raise a question
