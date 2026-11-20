---
tier: required
---
# Setup

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## Where the tool versions are pinned, and the steps from a clean checkout
<!-- The files that already say it: a version file, the README section, the
     setup script. This page points at them rather than repeating them. A
     version copied here is still "Node 18" the week the project moves to 20.
     Example: Source: `.tool-versions` · `README.md` · `bin/setup` -->

Source: ____

## Which services this needs and how to get each running locally
<!-- One entry per service, such as the database, cache, or queue, with the command or
     container that brings it up. Note anything that cannot run locally at
     all (a client's sandbox, a paid third-party API) and what stands in for
     it instead. Skipping a service here means setup fails at step 7 with no
     clue which dependency was never started.
     Example: Postgres | `docker compose up db` | none, always local
              Stripe | no local run | use test-mode keys from 1Password -->

| Service | How to run it locally | Stand-in if it cannot run locally |
| --- | --- | --- |

## The one command that proves setup worked
<!-- Not "run the tests" but the single command and its expected output, so a
     newcomer can tell a broken setup from a broken feature before they file
     a bug against the wrong thing. -->

    command here
    expected output here

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
