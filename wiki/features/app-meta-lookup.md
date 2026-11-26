# app-meta-lookup

Created: 2026-11-26 · Updated: 2026-11-26

An API client looks up a stored metadata value by its key and gets the value, nothing for an unknown key, or an error for a malformed key.

## Sub-features

- `meta-known`: `appMeta(key: "schema_version")` returns `"1"`.
- `meta-missing`: a well-formed key with no row, such as `no_such_key`, returns `null` with no error.
- `meta-invalid-key`: a key outside lowercase letters, digits, and underscores, or longer than 64 characters, returns `Invalid key` with code `BAD_REQUEST`.
- `meta-db-down`: with the database stopped, the field returns code `DATABASE_UNAVAILABLE`.

## How to get to it

Send `{ appMeta(key: "<key>") }` to `http://localhost:18000/graphql`.

## Driving it

Preconditions:

- Baseline preconditions from `README.md` hold.

- Query `{ known: appMeta(key: "schema_version") missing: appMeta(key: "no_such_key") }`. Result: `{"data":{"known":"1","missing":null}}`.
- Query `{ appMeta(key: "Bad-Key") }`. Result: `data.appMeta` is `null` and `errors[0].extensions.code` is `BAD_REQUEST`.
- Stop the database as in `schema-version-page`, query `appMeta(key: "schema_version")`, then restore. Result: `errors[0].extensions.code` is `DATABASE_UNAVAILABLE` with the message `Database unavailable`.
- Proof: `known-missing.json`, `invalid.json`, `db-down.json` in the evidence folder.

## Failure cases

- A malformed key never reaches the database and never returns a value.
- A stopped database returns the coded error, never a raw exception message.

## Gotchas

- Use `-d` with single quotes around the JSON and escaped double quotes around the key, or the shell strips them.

## Related

- [Features](README.md)
