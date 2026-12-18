# geocode-with-nominatim

Created: 2026-12-18 · Updated: 2026-12-18

| Status | Date | Decision |
| --- | --- | --- |
| accepted | 2026-12-18 | The import script geocodes new restaurants once through Nominatim and stores the coordinates |

## What forced this decision

The owner wants suggestions near the current location by default. The restaurant sheet has street addresses and districts but no coordinates, so distance cannot be computed without geocoding. Nominatim is an external service the project did not use before.

## Options considered

| Option | Why it was rejected |
| --- | --- |
| Google Geocoding API | More accurate in Vietnam, but it needs an API key and billing |
| Filter by district only, location after the MVP | Loses "near me", which the owner wants from the start |
| Geocode on every request | Slow, and it breaks Nominatim's usage policy |

## What was chosen

During import, each new restaurant without coordinates is geocoded once through Nominatim, at most one request per second, with a User-Agent naming the app and the standard library HTTP client. The coordinates are stored. A restaurant code already in the database keeps its coordinates unless the file gives new ones, and the owner can fix coordinates by hand in the file. A restaurant that fails geocoding is found by district only.

Source: `docs/technical-design.md`, section Import

## What becomes easier now

Search computes distance in Python with no runtime call to any map service.

## What becomes harder now

Nominatim is weak on Vietnamese alley addresses, so some coordinates are off by a street or a ward. A first import of about 430 restaurants takes about eight minutes.

## What is now hard to reverse

Little. Switching to another geocoder changes one function in the import script.

## Related

- [Architecture](../ARCHITECTURE.md)
- [Recommend through an agent](2026-12-18-recommend-through-an-agent.md)
