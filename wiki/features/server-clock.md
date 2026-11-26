# server-clock

Created: 2026-11-26 · Updated: 2026-11-26

An API client asks the backend what time it is and gets the current UTC time, date, weekday, year, and month.

## Sub-features

- `server-time`: `serverTime` returns an ISO 8601 timestamp with the `+00:00` offset.
- `server-date`: `serverDate` returns `YYYY-MM-DD`.
- `server-weekday`: `serverWeekday` returns the English weekday name.
- `server-year`: `serverYear` returns the year as an integer.
- `server-month`: `serverMonth` returns the English month name.

## How to get to it

Send a GraphQL query to `http://localhost:18000/graphql`. Each field is its own entry point.

## Driving it

Preconditions:

- Baseline preconditions from `README.md` hold.

- Run `date -u +%Y-%m-%dT%H:%M:%S` and note the result. Result: the UTC time to compare against.
- Query `{ serverTime serverDate serverWeekday serverYear serverMonth }` and save it as `clock.json`. Result: the five values agree with the UTC time you noted, and the weekday and month match the date.
- Query each field alone, such as `{ serverMonth }`. Result: each returns only its own value.
- Proof: `clock.json`, plus `run.txt` holding the `date -u` reading.

## Failure cases

- A query for a field that does not exist, such as `{ serverHour }`, returns `BAD_REQUEST` and no data.

## Gotchas

- Compare against `date -u`, never local time. Near UTC midnight, take the `date -u` reading before and after the request, and rerun if the date changed between them.

## Related

- [Features](README.md)
