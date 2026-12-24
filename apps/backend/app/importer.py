import argparse
import os
import sys
from collections.abc import Sequence
from pathlib import Path

from sqlalchemy.exc import DBAPIError

from app.db import get_engine, is_unavailable
from app.geocoding import DEFAULT_USER_AGENT, NominatimGeocoder
from app.repositories import catalog as catalog_repository
from app.services import catalog_import


def print_progress(done: int, total: int) -> None:
    if done == total or done % 25 == 0:
        print(f"geocoded {done}/{total}", file=sys.stderr, flush=True)


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="python -m app.importer",
        description="Import restaurants and dishes from a cleaned .xlsx file.",
    )
    parser.add_argument("path", type=Path)
    parser.add_argument(
        "--no-geocode",
        action="store_true",
        help="skip Nominatim, so restaurants without coordinates stay without",
    )
    args = parser.parse_args(argv)

    try:
        sheet = catalog_import.read_workbook(args.path)
    except Exception as error:
        print(f"cannot read {args.path}: {error}", file=sys.stderr)
        return 2
    if sheet.errors:
        for item in sheet.errors:
            print(f"row {item.row}, {item.column or 'sheet'}: {item.message}", file=sys.stderr)
        print(f"{len(sheet.errors)} problems found. Nothing was imported.", file=sys.stderr)
        return 1

    geocoder = (
        None
        if args.no_geocode
        else NominatimGeocoder(os.environ.get("NOMINATIM_USER_AGENT") or DEFAULT_USER_AGENT)
    )
    engine = get_engine()
    try:
        with engine.connect() as connection:
            stored = catalog_repository.stored_coordinates(connection)
        resolution = catalog_import.resolve_coordinates(
            sheet.restaurants, stored, geocoder, print_progress
        )
        with engine.begin() as connection:
            counts = catalog_repository.write_catalog(connection, resolution.restaurants)
    except DBAPIError as error:
        if not is_unavailable(error):
            raise
        print(
            "database unavailable: check that it is running and that DATABASE_URL is correct",
            file=sys.stderr,
        )
        return 3

    print(
        f"restaurants: {counts.restaurants_added} added, {counts.restaurants_updated} updated, "
        f"{counts.restaurants_hidden} hidden"
    )
    print(
        f"dishes: {counts.dishes_added} added, {counts.dishes_updated} updated, "
        f"{counts.dishes_hidden} hidden"
    )
    skipped = " (geocoding skipped)" if args.no_geocode else ""
    print(
        f"coordinates: {resolution.geocoded} geocoded, "
        f"{len(resolution.not_geocoded)} without coordinates{skipped}"
    )
    for code in resolution.not_geocoded:
        print(f"  no coordinates: {code}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
