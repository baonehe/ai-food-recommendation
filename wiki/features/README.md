# Features

Created: 2026-11-26 · Updated: 2026-11-26

One line per user-facing feature. Every recipe assumes the baseline and conventions below.

- [schema-version-page](schema-version-page.md): the home page shows the database schema version, or a message when it cannot
- [server-clock](server-clock.md): five GraphQL fields return the current UTC time, date, weekday, year, and month
- [app-meta-lookup](app-meta-lookup.md): a GraphQL field returns the stored value for a metadata key
- [health-and-version](health-and-version.md): GraphQL fields report that the backend is alive and which version it runs

## Baseline preconditions

- The stack from `Launch` in `.claude/skills/verify-ai-food-recommendation/SKILL.md` is up, and its `Doctor` passes.
- The database holds migration `0001`, so `app_meta` has the key `schema_version` with the value `1`.
- The frontend is at `http://localhost:13000/` and the API at `http://localhost:18000/graphql`.

## Driving conventions

- API features are driven with curl `POST` and a JSON body `{"query": "..."}`. The response is saved to the feature's evidence folder.
- Web features are driven with `browser-use` against the Chrome on port 19222. The page text is read after it stops showing `Loading…`.
- Evidence goes to `$HOME/.cache/verify-ai-food-recommendation/evidence/<feature>/`.

## Related

- [Verification skill](../../.claude/skills/verify-ai-food-recommendation/SKILL.md)
