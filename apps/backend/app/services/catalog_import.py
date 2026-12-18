from collections.abc import Callable, Mapping, Sequence
from dataclasses import dataclass, replace
from pathlib import Path

from openpyxl import load_workbook

from app.catalog import Restaurant
from app.geocoding import Geocoder
from app.services.catalog_rows import ParsedSheet, parse_sheet

Progress = Callable[[int, int], None]


@dataclass(frozen=True)
class Resolution:
    restaurants: tuple[Restaurant, ...]
    geocoded: int
    not_geocoded: tuple[str, ...]


def read_workbook(path: Path) -> ParsedSheet:
    workbook = load_workbook(path, read_only=True, data_only=True)
    try:
        return parse_sheet(workbook.worksheets[0].iter_rows(values_only=True))
    finally:
        workbook.close()


def resolve_coordinates(
    restaurants: Sequence[Restaurant],
    stored: Mapping[str, tuple[float, float]],
    geocoder: Geocoder | None,
    progress: Progress | None = None,
) -> Resolution:
    pending = [
        item
        for item in restaurants
        if (item.lat is None or item.lng is None) and item.code not in stored
    ]
    found: dict[str, tuple[float, float]] = {}
    missing: list[str] = []
    for done, item in enumerate(pending, start=1):
        coordinates = geocoder(item.address, item.district) if geocoder is not None else None
        if coordinates is None:
            missing.append(item.code)
        else:
            found[item.code] = coordinates
        if progress is not None:
            progress(done, len(pending))
    resolved = []
    for item in restaurants:
        if item.lat is not None and item.lng is not None:
            resolved.append(item)
            continue
        coordinates = stored.get(item.code) or found.get(item.code)
        if coordinates is None:
            resolved.append(item)
        else:
            resolved.append(replace(item, lat=coordinates[0], lng=coordinates[1]))
    return Resolution(tuple(resolved), len(found), tuple(missing))
