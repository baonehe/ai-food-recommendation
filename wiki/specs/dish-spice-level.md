# dish-spice-level

> [!SUCCESS] Approved
> Created `2026-12-22` · Updated `2026-12-22`

<!-- The contract of one feature, written before its code exists.
     `baozi spec-status` writes the status line: Approved once the user
     agrees, Draft when the spec reopens. Built marks a spec whose slices have
     all shipped. Set Updated whenever this file changes.
     Keep every heading, bold label, id, and table header in English, since
     `baozi spec-gate` reads them, and write the content in the project's
     language.
     The tasks of the slices cite every id below, UC, E, AC, S, EP, and SL, so
     an id keeps its number. To drop one, keep its id and write `Retired:` and
     the reason where its text was, such as `- E3: Retired: the lock moved to
     the identity provider`. New work takes the next free number. -->

<!-- -->

> [!SUMMARY]
> Every dish has a spice level from 0 to 3, including the dishes stored before this feature. The project owner sets it through the import file, and an API client reads it for one dish.

## Actors

- API client: reads the spice level of a dish it knows by id. No client needs it today, and until M4 returns dish ids, a caller takes the id from the database
- Project owner: sets the spice level of each dish through the import file, and deploys the version that adds it

## Use cases

The levels are 0 not spicy, 1 mild, 2 medium, and 3 very spicy. They describe the dish as the restaurant normally serves it, before the guest adds chili.

### UC1: Read the spice level of a dish

- **Actor and trigger:** an API client needs the spice level of a dish whose id it holds.
- **Happy path:**
  1. The client sends the `dish` query with the dish's id, without a token.
  2. The backend replies with the dish's id, name, and spice level.
- **Edge cases:**
  - E1: the id breaks the rule under EP1 → `BAD_REQUEST`, and the database is not queried
  - E2: no dish has the id → `dish` is null, with a `NOT_FOUND` error
  - E3: the dish is hidden, because the last import lacked it → it is returned like any other dish, since the planned history page still shows hidden dishes
  - E4: the token is missing, expired, or wrong → the dish is returned as usual, until milestone M3 puts the field behind a token
  - E5: the database cannot be reached → `DATABASE_UNAVAILABLE`
  - E6: the query runs while an import is changing the dish → the reply holds the old level or the new one, with no error

### UC2: Import dishes with their spice level

- **Actor and trigger:** the project owner has a cleaned `.xlsx` file whose `do_cay` column holds a level for every dish.
- **Happy path:**
  1. The owner runs the import command on the file.
  2. The import validates every row, stores each dish with its level, and prints the counts it prints today. A dish already stored takes the level in the file, like its other columns. The values "2" as text and 2.0 are valid, as in the price columns.
- **Edge cases:**
  - E7: a `do_cay` cell is empty, is not a number, is not a whole number such as `1.5`, or is outside 0 to 3 → the import prints every invalid row with its column and reason, and writes nothing. The template has no value for an unknown level, so the owner picks a level for every dish
  - E8: the file has no `do_cay` column, as every file made for today's 15-column template → the import prints a line that contains `missing columns: do_cay` and writes nothing
  - E9: the database is down or refuses the password → the import stops with an error and writes nothing
  - E10: two imports run at once → each one writes all of its file or nothing, and one that waits more than 2 seconds for a lock, or deadlocks with the other, stops with an error. A dish in both files holds the level of the import that committed last
  - E16: the import command and the database are on different versions, one with the spice level and one without → the import stops with an error and writes nothing

### UC3: Give the stored dishes a spice level

- **Actor and trigger:** the project owner deploys the version that adds the spice level, and its migration runs before the backend starts.
- **Happy path:**
  1. The owner deploys the new version.
  2. The migration gives every stored dish a level, hidden dishes included, and changes nothing else about them. A dish whose name contains the word "cay" or "ớt" gets level 2, and every other dish gets level 0. A dish keeps that level until an import file holds the dish, so a hidden dish may keep it for good.
  3. The backend starts and serves the level through UC1.
- **Matching rule:** the word has no letter or digit directly before or after it, so a space, a hyphen, or a bracket may touch it. Upper and lower case match, the Vietnamese accents must be the same, and both Unicode forms of an accented letter count as the same letter.
- **Origin of the levels:** the product owner chose these levels on 2026-12-22, and nobody has checked them dish by dish, so a level of 0 may be wrong until an import corrects it.
- **Edge cases:**
  - E14: the name holds the letters only inside another word or with other accents, such as "Trái cây" → the dish gets level 0
  - E15: the name denies the word, such as "Mì không cay" → the dish gets level 2, since the rule looks only for the word
  - E11: the database holds no dish → the migration succeeds
  - E12: the migration fails partway, or the database is down → the schema and the data stay as they were, and the new backend version does not start
  - E13: two processes run the migration at once → the levels are filled once. The other process finds nothing to do, or fails without changing data and its backend starts on the next attempt

## Acceptance criteria

- [ ] AC1: After the migration runs on a database holding visible and hidden dishes, "Mì cay", "MÌ CAY", "Lẩu (cay)", "Gà xào ớt" in both Unicode forms, and "Mì không cay" have level 2, "Trái cây" and "Phở bò" have level 0, and the other columns of every dish are unchanged · UC3, E14, E15
- [ ] AC2: The migration succeeds on a database with no dish · E11
- [ ] AC3: When the migration fails, the Alembic revision, the columns of `dishes`, and its rows are the same as before it ran, and the new backend version does not start · E12
- [ ] AC4: When two processes run the migration at once, every dish ends with the level the matching rule of UC3 gives it · E13
- [ ] AC5: The database rejects a direct write of -1, 4, or null as a dish's spice level, and an insert that leaves the level out, as an older import command sends · UC2, UC3, E16
- [ ] AC6: After an import of a file with the levels 0, 1, 2, and 3, `dish` returns the level in the file for each dish. After a second import with other levels, it returns the new ones · UC1, UC2
- [ ] AC7: When five rows hold an empty cell, the text "cay", 1.5, -1, and 4 under `do_cay`, the import prints one line per row with its number, the column name, and the reason, and the database is unchanged · E7
- [ ] AC8: A file without the `do_cay` column prints a line that contains `missing columns: do_cay`, and the database is unchanged · E8
- [ ] AC9: With the database down or the password wrong, the import exits with a non-zero code and writes nothing · E9
- [ ] AC10: When two imports of the same dishes with different levels run at once, each import that exits with 0 has written its whole file, each other one has written nothing, and every dish holds the level of the import that committed last · E10
- [ ] AC11: `dish` returns a hidden dish with its level · E3
- [ ] AC12: `dish` returns the same result with no token and with a wrong token, for as long as M3 has not shipped · E4
- [ ] AC13: `dish` returns `BAD_REQUEST` for the ids "abc", "0", "05", "-1", and "9223372036854775808", and `NOT_FOUND` for a valid id that no dish has · E1, E2
- [ ] AC14: With the database stopped, `dish` returns `DATABASE_UNAVAILABLE` · E5
- [ ] AC15: `dish` queries sent while an import changes the level return only the old or the new level, with no `errors` · E6
- [ ] AC16: `docs/PRD.md` lists `do_cay` in the import template. It and `PRODUCT.md` say that the MVP stores and returns the spice level but does not use it in the profile, the search, or the agent. The technical design holds the new column, the new field, and its exception to the token rule. `docs/architecture/README.md` names the same exception, and M3 in the roadmap says that it puts the field behind a token · UC1, UC2

## Frontend

None: the feature is backend only, and no screen shows the spice level yet.

## Backend API

- Conventions: GraphQL only. Errors use GraphQL `errors` with `extensions.code`. No pagination, since the field returns one dish. `docs/technical-design.md` requires a token on every new field, and this one is an exception until sign-in exists.

### EP1: POST /graphql

- **Does:** the new query field `dish(id: ID!): Dish` returns one dish with its spice level, for UC1. No field returns a dish today.
- **Who may call it:** anyone, with or without a token. Milestone M3, which adds sign-in, puts the field behind a token.
- **Safe to retry:** yes, it only reads.
- **Side effects:** None

| Request field | Type | Required | Rule |
| --- | --- | --- | --- |
| id | ID! | yes | Digits only, no leading zero, from 1 to 9223372036854775807 |

| Response field | Type | Notes |
| --- | --- | --- |
| dish | Dish | Null when the reply holds an error |
| dish.id | ID! | The id of the request |
| dish.name | String! | The dish's name as imported |
| dish.spiceLevel | Int! | 0, 1, 2, or 3 |

| Errors: status | Code | When |
| --- | --- | --- |
| 200 | BAD_REQUEST | The id breaks its rule, or the query has a syntax or validation error |
| 400 | None, plain text | The request holds no runnable query, as for every field today |
| 200 | NOT_FOUND | No dish has the id |
| 200 | DATABASE_UNAVAILABLE | The database cannot be reached |
| 200 | INTERNAL_ERROR | Any other failure, with its message masked |

## Data

- `dishes` table: changed · a new required spice level, a whole number from 0 to 3 that the database itself enforces
- Import template (`.xlsx`): changed · a new required column `do_cay`, a whole number from 0 to 3, which makes 16 columns

## Out of scope

- Any screen that shows the spice level
- Spice level in the profile, the search, the ranking, or the agent. `docs/PRD.md` leaves spice level out of the MVP, and this feature brings in only its storage, its import, and one API field
- The planned `DishCard` type of the chat and the history
- Telling a level the migration set apart from one an import set, in the database or the API
- A query that lists dishes, and pagination
- Changing a spice level any way other than an import, once the migration has run
- The error code for an `id` variable that GraphQL itself refuses, such as null, since every field shares that handling

## Open questions

## Slices

| Id | Slice | Covers | After | Task |
| --- | --- | --- | --- | --- |
| SL1 | Spice level stored, imported, and returned | EP1, AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC15, AC16 | | 2026-12-22-dish-spice-level |

## Related

- [Use GraphQL](../decisions/2026-11-03-use-graphql.md)
- [Architecture](../ARCHITECTURE.md)
- [health-status](health-status.md)
