# CI report for MR {{MR}}

> [!NOTE] Pending
> Created `{{DATE}}` · Updated `{{DATE}}` · Branch `{{BRANCH}}` · MR `{{MR}}`

<!-- The client reads this page and fixes the CI themselves, so write it under
     .claude/rules/writing.md. Baozi writes it when the project's ci-fix is
     report, and changes no file, pushes nothing, and reruns nothing.
     One H3 under Red checks for each red check, in the order the checks failed.
     Quote logs after removing tokens, passwords, emails, and internal URLs.
     When a later watch finds the checks green, set Status to Complete, set
     Updated, and add the line `Closed: <YYYY-MM-DD>` under the Status callout.
     ci-push-guard-hook.sh lifts its push block for the branch when it sees that
     line. -->

## Summary
<!-- Two or three sentences: how many checks are red, the one thing to do first,
     and whether any failure comes from this MR's diff. -->

## Red checks

### {{CHECK}}

- **Kind:** <one Kind from the table in baozi-fix-ci.md step 4, written as it appears there>
- **Root error:** <the error line from the log, with `file:line` when the log gives one>
- **Likely cause:** <what broke and where, as `file:line`>
- **Proposed fix:** Not applied. <a description or a suggested diff>
- **Comes from:** <this MR's diff, or already on the target branch, with the command or run that shows it>
- **Flaky:** <No. Or the evidence that the error is timing or network shaped, and a suggestion to rerun the check>

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
