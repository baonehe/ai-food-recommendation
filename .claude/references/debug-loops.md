# Debug loops

Use this ladder for `/b-implement-debug` step 3 when the existing failing test does not catch the user's exact symptom.

## Ladder

Try these in order. Stop at the first loop that is fast, repeatable, runnable without the user, and red on the exact symptom.

1. A failing test at the highest seam that reaches the bug: unit, integration, or end to end.
2. A curl or HTTP script against a running development server.
3. A CLI invocation with fixture input whose output is diffed against a known-good snapshot.
4. A headless browser script that drives the UI and asserts on the DOM, console, or network.
5. A replay of a redacted captured request, payload, trace, or event log through the code path.
6. A throwaway harness that starts the smallest needed part of the system and calls the failing path.
7. A property or fuzz loop that searches many inputs for the exact wrong result.
8. A bisection harness that can run under `git bisect run` across known-good and bad states.
9. A differential run that sends the same input through two versions or configurations and compares their output.

## Intermittent bugs

Raise the reproduction rate during diagnosis. Loop the trigger, run cases in parallel, add load or resource pressure, narrow timing windows, or inject a delay that exposes the race. Record the method and the observed rate. Remove diagnostic stress and delays before the fix is complete. A sleep, retry, or skip is never the fix.

## No loop

When no rung produces a red command, stop before any hypothesis. List every rung tried and what prevented a useful signal. Ask the user for one of these:

- access to an environment where the symptom occurs;
- a redacted artifact, such as a HAR file, log dump, core dump, trace, or timestamped recording;
- leave to add temporary instrumentation in that environment.

End with `→ Next: ask the user`.

## Related

- [The debug command](../commands/b-implement-debug.md)
