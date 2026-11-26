# Review brief of graphql-app-name

> [!NOTE] Draft
> Created `2026-11-26` · Updated `2026-11-26` · Round `1`

## What this PR does

The GraphQL `AppInfo` type gains a non-null `appName` field that returns the constant `"AI Food Recommendation"`, and the home page requests it and shows `App name: AI Food Recommendation` above the schema version line.

```mermaid
flowchart TD
  page["page.tsx sends AppInfo query with appName and dbSchemaVersion"] --> resolver["Query.app_info in schema.py"]
  resolver --> db{"get_schema_version succeeds?"}
  db -->|"yes"| ok["AppInfo with APP_NAME and the schema version"]
  db -->|"OperationalError"| down["DATABASE_UNAVAILABLE, data null"]
  ok --> state{"toState: appName and dbSchemaVersion both present?"}
  state -->|"yes"| two["Two p elements: App name, then Schema version"]
  state -->|"no"| alert["Generic alert: Something went wrong"]
  down --> dbmsg["Alert: The database is unavailable"]
```

## Techniques

### Module constant behind a Strawberry field

A Strawberry `@strawberry.type` class declares GraphQL fields from its annotated attributes, and a resolver builds an instance of it. A plain attribute with no resolver of its own returns whatever value the instance holds.

`AppInfo.app_name: str` is such an attribute. The `app_info` resolver at `schema.py:75` passes `app_name=APP_NAME`, the constant at `schema.py:37`, in the same constructor call that reads the schema version, so both fields share one database call and one error path.

### Narrowing a nullable response into a tagged state

A discriminated union lets a component branch on one `status` field and gives each branch only the data it needs. A value that may be missing is checked once, at the point where the union is built.

`toState` in `page.tsx:24-37` reads `appName` and `dbSchemaVersion` with optional chaining and returns the `UNKNOWN_ERROR` state unless both are non-null. The `value` state now carries both strings, and the render at `page.tsx:55-60` shows them as two paragraphs.

## Business flow

A visitor to the home page now sees the application name on its own line above the schema version.

```mermaid
flowchart TD
  subgraph Before
    b1["Home page"] --> b2["Schema version: 1"]
  end
  subgraph After
    a1["Home page"] --> a2["App name: AI Food Recommendation"]
    a2 --> a3["Schema version: 1"]
  end
```

## Trade-offs

- `{ appInfo { appName } }` fails with `DATABASE_UNAVAILABLE` when Postgres is down, although the name needs no database, because the resolver reads the schema version before it builds `AppInfo`.
- The name `"AI Food Recommendation"` exists as a literal in `schema.py` and again as the frontend metadata title, with no shared source, so a rename in one place leaves the other unchanged.
- A frontend from this branch against a backend without `appName` shows only the generic alert, because the page treats a missing `appName` as an error.
- The `schema-version-page` live drive expects the page text to equal `Schema version: 1`, and the page now has two lines, so `wiki/features/schema-version-page.md` stays stale until `/baozi-verify-features` updates it.

## Developer decisions

- 2026-11-26: `appName` is a constant in `schema.py` beside `APP_VERSION`, not a service function, because a service would add a layer for a literal.
- 2026-11-26: the resolver keeps one database call for the whole `appInfo`, so `appName` fails together with `dbSchemaVersion` when the database is down.
- 2026-11-26: a response missing either field shows the generic error, so the page never shows one line without the other.
- 2026-11-26: `wiki/features/` and `wiki/operations/` are not edited in this task.

## What to learn

- **Where it fits.** A fixed value that a client reads alongside other fields of one object can live as a constant passed into the type's constructor.
- **Where it stops.** Once the constant must answer while a sibling field's data source is down, the sibling needs its own field resolver so each field fails on its own.
- **To practise.** Move `db_schema_version` into a `@strawberry.field` method on `AppInfo` in a scratch branch and check which errors `{ appInfo { appName } }` returns with the database stopped.

Keywords: `strawberry field resolver` · `discriminated union` · `GraphQL partial errors`

## Related

None
