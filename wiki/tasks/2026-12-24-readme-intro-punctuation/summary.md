# Summary of readme-intro-punctuation

> [!NOTE] Draft
> Created `2026-12-24` · Updated `2026-12-24` · Kind `quick` · Risk `low`

## What changed

The request was to fix the punctuation of one sentence in the introduction of `README.md` without changing its meaning.

- `README.md`: the second sentence of the introduction no longer has a comma before "and never claims", because "suggests" and "claims" share the subject "It".

## Test

The user agreed to add no test file, because a test that pins one comma would fail on every later edit of that sentence and catch no real defect. A search for the corrected sentence replaces it:

    grep -c "from the database and never claims to know what a dish contains\." README.md

It printed 0 before the change and 1 after it.

The full suite passed after the change, run with `baozi test-run .`: 295 backend tests and 60 frontend tests, 0 failed. None of these tests reads `README.md`.

## Review

No findings. `baozi-code-reviewer` ran the `code-review` source at level medium and the `standards` source, and confirmed that the sentence keeps its meaning.

## Commit

`docs: remove an extra comma from the README introduction`, on the branch `feat/home-version`. Not committed yet, because the user asked for no commit.

## Related

- [README](../../../README.md)
