# schema-version-page

Created: 2026-11-26 · Updated: 2026-11-26

A visitor opens the home page and sees the schema version of the database. When the database cannot answer, the visitor sees a plain message instead.

## Sub-features

- `version-shown`: the page shows `Schema version: 1`.
- `loading-status`: while the request is pending, the page shows `Loading…` with `role="status"`.
- `db-down-message`: with the database stopped, the page shows `The database is unavailable. Try again in a moment.` with `role="alert"`.

## How to get to it

Open `http://localhost:13000/` in a browser. The page has no other entry point.

## Driving it

Preconditions:

- Baseline preconditions from `README.md` hold.

- Open the page. Run the browser snippet from `Drive` in the skill with `<feature>` set to `schema-version-page`. Result: the polled text is `Schema version: 1`.
- Failure drive. Run `docker compose stop db` with the env prefix from `Launch`, then open a fresh tab with the same snippet. Result: the polled text is `The database is unavailable. Try again in a moment.`
- Restore. Run `docker compose start db`, then `docker compose up -d --wait --wait-timeout 120` with the same prefix.
- Proof: `ok.png` and `ok.txt` for `version-shown`, `db-down.png` and `db-down.txt` for `db-down-message`, in the evidence folder.

## Failure cases

- Database stopped: the page shows the database message above and never `Schema version`.
- Backend unreachable: the page shows `Something went wrong. Try again in a moment.` and no raw error text.

## Gotchas

- The page keeps its answer for the life of the tab. Open a fresh tab for each drive.
- The backend answers browsers only for the origin in `FRONTEND_ORIGIN`. `Launch` sets it to `http://localhost:13000`, so the page must be opened at that exact address, not `127.0.0.1`.
- `Loading…` is replaced within milliseconds on a healthy stack. `loading-status` is covered by the component test, so a live drive does not need to catch it.

## Related

- [Features](README.md)
