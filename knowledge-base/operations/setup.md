# Setup

Created: 2026-11-03 · Updated: 2026-11-03

## Where the tool versions are pinned, and the steps from a clean checkout

Source: none yet. The repository has no version file, README, or setup script on 2026-11-03. The playbook's Step 4 says the README will hold the clone, env, and run steps.

## Which services this needs and how to get each running locally

No compose file exists yet. The rows below are the agreed plan.

| Service | How to run it locally | Stand-in if it cannot run locally |
| --- | --- | --- |
| PostgreSQL | A Postgres container in Docker Compose. Supabase is for production only | None, always local |
| Redis | Not used until a measured need appears | None |
| OpenAI API | Cannot run locally | A dev API key in `.env` for manual runs. Tests mock the AI provider |

## The one command that proves setup worked

None yet. There is nothing to set up until the first app code lands.

    command: none yet
    expected output: none yet
