# architecture-scan

Created: 2026-10-26 · Updated: 2026-10-31

An investigation for "what should we refactor?" that ranks code hot spots and opens a small refactor task for each accepted candidate.

## Use when

The user wants to find architecture work or asks what to refactor next. `/b-task` chooses this playbook with Kind `investigation`, so the scan changes no product code.

## Chain

`/b-task` writes the investigation summary. Each accepted candidate starts its own `/b-task` with Kind `refactor`.

## Steps

### In `/b-task`

Use Kind `investigation`, pick a short slug, run `sh .claude/scripts/task-new.sh --kind investigation . <slug>`, and write no requirement. Then:

1. Take the direction the user names as the scan scope. With no direction, read the recent history with `git log --stat` and `git log --name-only`, then rank files by repeated edits and co-change. A hot file is a lead, not a finding by itself.
2. Read `ARCHITECTURE.md`, `CONVENTIONS.md`, `GLOSSARY.md`, and related entries in `decisions/`. Use the vocabulary in `../skills/requesting-code-review/review-domains/design.md` when judging modules and interfaces. Name a candidate that conflicts with a recorded decision only when the observed friction makes that decision worth reopening.
3. Send one sub-agent the bounded scan scope and the relevant files from step 2. It walks the code for friction, inspects callers and tests, and applies the deletion test to each module it suspects is shallow: if the module, wrapper, or layer were removed, what behaviour or recorded boundary would be lost? Verify its cited paths in the main session. Keep a candidate only when the answer reveals needless complexity or a concrete design problem.
4. In `summary.md` from `investigation-summary.md`, write `## Candidates` ranked strongest first. Use only Strong, Worth exploring, or Speculative for strength. For each candidate, give its files, observed problem with history or code citations, specific solution, test seam, and Mermaid before and after. End with `## Top recommendation`. Include rejected leads and why in Evidence.
5. Use `bao-html-page` to write an offline page in the task folder. Show before and after shapes as inline SVG, the cited evidence, and the ranking. Run `html-check.sh` on it and link it from `summary.md`.
6. Ask the user which candidates to take. Start an independent `refactor` task through `/b-task` for each accepted one. For a candidate rejected for a lasting project reason, propose an ADR in `decisions/` through `/b-knowledge`. Apply it only after `/b-knowledge` receives the user's approval; do not write that decision here.
7. Run `no-change-check.sh` for the investigation task. Product code stays unchanged.

Report the ranked candidates and the offline page from `summary.md`. Stop here.

## Evidence

The ranked `summary.md` cites code and `git log` observations, and the offline page shows the same before and after shapes.

## Move out

An accepted candidate becomes a `refactor` task with its own plan and tests.

## Checks

`no-change-check.sh` refuses product changes made since `task-new.sh` started the task, and `html-check.sh` checks the offline page. The ranking needs human judgment.

## Summary shape

The destination, ranked candidates with files, problem, solution, test seam, before and after diagrams, the top recommendation, the offline page path, and rejected leads.
