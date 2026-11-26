# health-and-version

Created: 2026-11-26 · Updated: 2026-11-26

An operator checks that the backend is alive and which version it runs, without touching the database.

## Sub-features

- `health-ok`: `health` returns `ok`.
- `version-reported`: `appVersion` returns the version in `apps/backend/pyproject.toml`.
- `health-without-db`: `health` still returns `ok` with the database stopped.

## How to get to it

Send `{ health appVersion }` to `http://localhost:18000/graphql`.

## Driving it

Preconditions:

- Baseline preconditions from `README.md` hold.

- Query `{ health appVersion }`. Result: `{"data":{"health":"ok","appVersion":"0.1.0"}}`.
- Stop the database as in `schema-version-page`, query `{ health }`, then restore. Result: `{"data":{"health":"ok"}}`.
- Proof: `health-version.json` and `health-no-db.json` in the evidence folder.

## Failure cases

- None. The fields read no state that can fail.

## Gotchas

- Do not add `appInfo` to the same query for `health-without-db`. A failing `appInfo` sets all of `data` to `null`, which hides `health`.

## Related

- [Features](README.md)
