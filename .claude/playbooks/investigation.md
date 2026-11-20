# investigation

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a question about the project or an outside primary source, answered with cited evidence and no change to the project.

## Use when

A question such as how X works, why Y fails, or what an official document, specification, library source, or vendor API requires. This includes how the source recommends doing something. Not when the asker already knows the defect and wants it fixed, which is `fix`.

## Chain

`/baozi-task` alone. It ends in `summary.md`.

## Steps

### In `/baozi-task`

Pick a short slug without a stop, run `sh .claude/scripts/task-new.sh --kind investigation . <slug>`, and write no requirement. Then:

1. Send one sub-agent the bounded question. It reads the relevant code, official documents, source, and traces, changes no file, and returns each claim beside the citation that supports it.
2. Use only primary sources. Cite project code as `path:line`, and a run as a command and its output. For an outside claim, read the official documentation URL, specification, library source, or vendor API that owns it. When the source has a version, use the exact version pinned in the project manifest. Return the URL, version, and relevant section with each claim. A blog, tutorial, or roundup does not count. If no version is pinned or the source cannot be verified, mark the claim unverified.
3. In the main session, review the returned evidence, run `sh .claude/scripts/task-doc.sh . <task-name> investigation-summary`, and fill `summary.md`. Keep one citation beside every claim.
4. In the main session, run `sh .claude/scripts/no-change-check.sh . <task-name>`. If it refuses, undo each change it names and run it again.

Report the slug, the answer, and the path of `summary.md`. Stop here.

## Evidence

The answer in `summary.md`, each claim with its citation.

## Move out

The answer is a defect to fix. A new `fix` task starts from it.

## Checks

`no-change-check.sh` refuses a change outside the task folder made since `task-new.sh` started the task, so changes that were already in the working tree do not count. Whether the answer is right is judgment.

## Summary shape

The question, the answer, and the evidence for each claim.

## Related

- [The task command](../skills/baozi-task/SKILL.md)
- [The prototype playbook](prototype.md)
