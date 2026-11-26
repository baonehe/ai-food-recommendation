---
tier: required
---
# Testing

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## What is tested, and at what level
<!-- One row per layer or component. "Unit" and "none yet" are both answers;
     leave a row out and two engineers guess differently at what a green
     pipeline proves.
     Example: pricing engine | unit + integration
              checkout flow | end to end only, against staging -->

| Layer or component | Test level |
| --- | --- |

## What is deliberately not tested, and why
<!-- Without this, every reviewer re-opens the same argument, and nobody can
     tell a deliberate gap from an oversight. -->

## Where the suite runs, and who can waive a failing check
<!-- Local, CI, or both, and whether they run the same subset. Then the role
     that may merge on red, and what they must write down when they do. -->

## Handover checklist
<!-- The handover step of `/baozi-build` walks this table row by row. A row
     with no pass condition is one it cannot verify and has to ask you about.
     "Blocks" separates a stop-ship reason from advice. Without it, the
     handover step either blocks on
     something trivial or waves through something that should have stopped
     it. The commands live in `operations/commands.md`; name the step.
     Example: run the suite | before PR | all green, none skipped | yes
              upload a large file on Safari iOS | before handover | not
              truncated | yes -->

| Step | When | Pass condition | Blocks |
| --- | --- | --- | --- |

## Performance targets the client agreed to
<!-- Numbers the client actually agreed to, not aspirations, or `None
     agreed.`, which is a valid answer.
     Example: checkout API | p95 under 400ms | in the SOW -->

| Scenario | Target | Agreed where |
| --- | --- | --- |

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
