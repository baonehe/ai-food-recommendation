---
tier: required
---
# Commands

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## The command that starts the app locally, and the port it binds
<!-- Not "npm start" alone. Name the port too, and the env var that changes it
     when two projects on this machine want the same one. Without the port,
     a newcomer starts the app, gets a silent bind conflict, and burns twenty
     minutes guessing which of their other terminals is squatting on it. -->

    command here
    port: ____, override with ____

## The command for the full suite, and for a single file or test
<!-- Both, not just the first. The full run is too slow to use while
     writing one test, and without the narrow form a developer either waits
     out the whole suite every time or skips testing the thing they're
     actually changing.
     Baozi runs the single file command on the test files a task changes, and
     the full suite once before the handover. Put {file} where one path goes
     (the command then runs once per file), or {files} where every path goes
     in one run. A command with neither gets the paths added at the end.
     Related tests is optional: a command that runs the tests tied to changed
     source files, such as `npx jest --findRelatedTests {files}`. Write "none"
     when the project has no such command. -->

    full suite:
    single file or test:
    related tests:

## The command for a production build, and where the output lands
<!-- The exact output path. Deploy or Docker steps reference this path by
     name; get it wrong here and the deploy step copies nothing, or copies
     last week's build, and nobody notices until it's live. -->

    build: command here
    output path: ____

## The commands to apply pending migrations and to create a new one
<!-- Two separate commands, not one. Confusing them is how a developer
     either applies nothing when they meant to scaffold a new migration, or
     generates an empty migration file when they meant to run the pending
     ones. -->

    apply pending:
    create new:

## The command to check lint, and the one that auto-fixes
<!-- If there is no auto-fix command, say so. A developer who assumes one
     exists will go looking for it instead of fixing violations by hand.
     Baozi runs the check command once at the end of every turn that changed
     code, and sends Claude back to fix what it reports. Keep it under a
     minute, or write "none".
     Format one file is the formatter for a single file, with {file} unquoted
     where the path goes, such as `npx prettier --write {file}`. Baozi runs it
     after each file Claude writes outside .claude/ and wiki/, and
     stops it after 20 seconds. Write "none" when the project has no formatter. -->

    check:
    auto-fix (or "none"):
    format one file (or "none"):

## The command to check types
<!-- The command that type-checks the whole project without emitting a build,
     such as `npx tsc --noEmit` or `mypy .`. Baozi runs it with the full suite,
     the lint check, and the build before every handover. Write "none" when the
     project has no type checker, so the handover says so instead of guessing. -->

    typecheck:

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
