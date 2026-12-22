# Changelog

## 0.1.0 - 2026-12-23

### Added

- `docker compose up` starts Postgres, the backend, and the frontend together, and applies pending database migrations.
- The home page shows the database schema version, and a readable message when the backend or the database does not answer.
- The GraphQL API at `/graphql` answers `appInfo`, `appMeta(key)`, `appVersion`, and `health`, and every error carries a code in `extensions.code`.
- The GraphQL API returns the server's UTC clock through `serverTime`, `serverDate`, `serverWeekday`, `serverMonth`, and `serverYear`.
- An import command loads restaurants and dishes from an `.xlsx` file. It writes nothing when a row is invalid, records each restaurant's new ward and old district, and looks up missing coordinates with Nominatim.
- The OpenAPI document reports the backend's package version.
- A production image and a Render Blueprint for the backend.

### Fixed

- The OpenAPI document names the API AI Food Recommendation API.
- Screen readers announce the home page's loading text as a status.
