---
name: blast-radius
description: Use when a change looks small but touches something other code depends on, such as a library call, a shared type, a wire format, a lifecycle hook, or a config default, and you need to know what it could break outside the diff before it ships. Proves the one fact the change is safe because of by running real code.
---

# Blast radius

## Overview

Listing the callers is not the job. Grep does that in a second. The job is the breakage grep won't show you.

**Core principle.** A blast-radius writeup that sounds right is worthless, because it reads as convincing whether or not it is true. Find the one fact the change is safe because of, and prove it by running code.

This is not `doubt-driven-development`. That skill challenges a decision you are making. This one traces what an already-written change does to code it never touched.

## When to use

- A small diff you don't yet trust
- A change to something shared: a library version or call, a type other modules import, a serialized shape, a DB column, a feature flag, a default value
- Someone asks "what could this break?"

**Skip it for** changes whose every effect is inside the diff and pinned by a test.

## How sure are you

For each fact the change's safety rests on, push it as far down this ladder as is cheap, and say where it stopped:

1. **You said so.** Worthless on its own.
2. **You pointed at the line.** A real `file:line`, in this repo or in the library's own source.
3. **You showed the bad case can't happen.** You walked the failure step by step and it does not reach.
4. **You ran it.** A script or test calls the real code and fails loudly if you are wrong.
5. **You reproduced it in the running app.**

Rung 4 is usually one small script that imports the same library version the project ships and calls the exact function you are worried about.

## The process

1. **Read.** Read the diff, every symbol it adds, changes, or deletes, and what it now does differently, including the part the diff doesn't spell out. Read the commit messages and the PR for intent.
2. **Find the one fact.** Most changes that look risky are safe because of a single fact, such as "this call only drops cache entries that are already dead". If that fact holds, most of the risky cases clear at once. Spend your time here, not on a long list of maybes.
3. **Look where grep stops.** Read the source of the library you call, at the version the lockfile pins, plus any local patch. Work out when things run: async ordering, startup and teardown, retries. Follow what a symbol search misses: a JSON payload, a DB column, a wire format, another language reading the same bytes, a feature flag, code three hops downstream.
4. **Weigh each risk.** Give it a real likelihood and a real cost. Keep the confirmed risks, and list the checked-and-cleared ones separately. Cite a real `file:line`. A search that finds nothing is still an answer, so say what you searched. Never invent a caller or an API.
5. **Prove the one fact.** Write a script or test that runs the real code, run it, and paste the output.

## What to hand back

- **What it does.** What changed, including the part that isn't obvious.
- **The one fact it's safe because of.** State it, with the rung it reached and the proof. If you could not prove it, write `unproven`.
- **Risks.** For each one, give how it breaks, the `file:line`, its likelihood and cost, and how to check it. Paste the proof for the ones that matter.
- **Cleared.** What you checked, and why it is fine.
- **Before you merge.** The cheapest test or repro that would catch the real bug, including the script you wrote.

## Red flags

- A list of callers presented as the analysis
- Twenty "might" risks and no single fact the change rests on
- A safety claim stopped at rung 1 or 2 when rung 4 was one script away
- Reasoning about a library from its docs when its source is in the dependency tree
- A `file:line` you did not open

## Verification

- [ ] The one safety fact is named, with the rung it reached
- [ ] That fact was proven by running real code, or is marked `unproven`
- [ ] Every risk cites a real `file:line` and a way to check it
- [ ] Cleared risks are listed separately from confirmed ones

Adapted from the `blast-radius` skill in poteto's pstack (MIT License, © 2026 Lauren Tan).
