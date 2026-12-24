from collections.abc import Callable, Iterator, Sequence
from dataclasses import replace
from pathlib import Path
from typing import Any

import pytest
from sqlalchemy import Connection, delete, event, select

from app.catalog import Dish, Restaurant, Shift
from app.db import get_engine
from app.repositories.catalog import (
    dishes,
    opening_shifts,
    restaurants,
    stored_coordinates,
    write_catalog,
)
from app.services.catalog_import import read_workbook, resolve_coordinates

RowFactory = Callable[..., list[Any]]
WorkbookWriter = Callable[[Sequence[Sequence[Any]]], Path]

FIRST = Restaurant(
    code="quan-thu-nghiem-01",
    name="Quán Thử Nghiệm 01",
    address="1 Đường Thử Nghiệm",
    ward="Phường Xuân Hòa",
    old_district="Quận 3",
    lat=10.78,
    lng=106.69,
    shifts=(Shift(360, 600), Shift(960, 1260)),
    style="Bình dân",
    note=None,
    dishes=(
        Dish("Bún thử nghiệm", "Món nước", False, 40000, 55000, 1),
        Dish("Cơm thử nghiệm", "Cơm", False, None, None, 0),
    ),
)
SECOND = replace(
    FIRST,
    code="quan-thu-nghiem-02",
    name="Quán Thử Nghiệm 02",
    lat=None,
    lng=None,
    shifts=None,
    dishes=(Dish("Bánh mì thử nghiệm", "Bánh mì", True, 20000, None, 2),),
)


class RecordingGeocoder:
    def __init__(self, answer: tuple[float, float] | None) -> None:
        self.answer = answer
        self.calls: list[tuple[str, str]] = []

    def __call__(self, address: str, ward: str) -> tuple[float, float] | None:
        self.calls.append((address, ward))
        return self.answer


@pytest.fixture
def connection() -> Iterator[Connection]:
    with get_engine().connect() as connection:
        transaction = connection.begin()
        connection.execute(delete(dishes))
        connection.execute(delete(opening_shifts))
        connection.execute(delete(restaurants))
        try:
            yield connection
        finally:
            transaction.rollback()


def restaurant_state(connection: Connection) -> dict[str, tuple[object, ...]]:
    rows = connection.execute(
        select(
            restaurants.c.code,
            restaurants.c.lat,
            restaurants.c.lng,
            restaurants.c.hours_known,
            restaurants.c.hidden,
        )
    )
    return {code: (lat, lng, hours_known, hidden) for code, lat, lng, hours_known, hidden in rows}


def dish_state(connection: Connection) -> dict[str, bool]:
    rows = connection.execute(select(dishes.c.name, dishes.c.hidden))
    return {name: hidden for name, hidden in rows}


def shift_state(connection: Connection) -> list[tuple[int, int]]:
    rows = connection.execute(
        select(opening_shifts.c.opens_min, opening_shifts.c.closes_min).order_by(
            opening_shifts.c.opens_min
        )
    )
    return [(opens, closes) for opens, closes in rows]


def test_geocoding_runs_only_for_restaurants_without_any_coordinates() -> None:
    third = replace(SECOND, code="quan-thu-nghiem-03", address="3 Đường Thử Nghiệm")
    geocoder = RecordingGeocoder((10.77, 106.70))
    progress: list[tuple[int, int]] = []

    resolution = resolve_coordinates(
        [FIRST, SECOND, third],
        {"quan-thu-nghiem-02": (10.76, 106.68)},
        geocoder,
        lambda done, total: progress.append((done, total)),
    )

    assert geocoder.calls == [("3 Đường Thử Nghiệm", "Phường Xuân Hòa")]
    assert progress == [(1, 1)]
    assert [(item.lat, item.lng) for item in resolution.restaurants] == [
        (10.78, 106.69),
        (10.76, 106.68),
        (10.77, 106.70),
    ]
    assert (resolution.geocoded, resolution.not_geocoded) == (1, ())


def test_coordinates_in_the_file_win_over_stored_ones() -> None:
    resolution = resolve_coordinates([FIRST], {"quan-thu-nghiem-01": (10.70, 106.60)}, None)

    assert (resolution.restaurants[0].lat, resolution.restaurants[0].lng) == (10.78, 106.69)


def test_failed_or_skipped_geocoding_leaves_the_restaurant_without_coordinates() -> None:
    failed = resolve_coordinates([SECOND], {}, RecordingGeocoder(None))
    skipped = resolve_coordinates([SECOND], {}, None)

    for resolution in (failed, skipped):
        assert (resolution.restaurants[0].lat, resolution.restaurants[0].lng) == (None, None)
        assert resolution.not_geocoded == ("quan-thu-nghiem-02",)


def test_a_first_import_adds_restaurants_shifts_and_dishes(connection: Connection) -> None:
    counts = write_catalog(connection, [FIRST, SECOND])

    assert (counts.restaurants_added, counts.restaurants_updated, counts.restaurants_hidden) == (
        2,
        0,
        0,
    )
    assert (counts.dishes_added, counts.dishes_updated, counts.dishes_hidden) == (3, 0, 0)
    assert restaurant_state(connection) == {
        "quan-thu-nghiem-01": (10.78, 106.69, True, False),
        "quan-thu-nghiem-02": (None, None, False, False),
    }
    assert shift_state(connection) == [(360, 600), (960, 1260)]
    assert stored_coordinates(connection) == {"quan-thu-nghiem-01": (10.78, 106.69)}


def level_state(connection: Connection) -> dict[str, int]:
    rows = connection.execute(select(dishes.c.name, dishes.c.spice_level))
    return {name: level for name, level in rows}


def test_each_import_stores_the_levels_of_its_file(connection: Connection) -> None:
    write_catalog(connection, [FIRST, SECOND])
    assert level_state(connection) == {
        "Bún thử nghiệm": 1,
        "Cơm thử nghiệm": 0,
        "Bánh mì thử nghiệm": 2,
    }
    changed = replace(
        FIRST,
        dishes=(
            replace(FIRST.dishes[0], spice_level=3),
            replace(FIRST.dishes[1], spice_level=2),
        ),
    )
    plain = replace(SECOND, dishes=(replace(SECOND.dishes[0], spice_level=0),))

    write_catalog(connection, [changed, plain])

    assert level_state(connection) == {
        "Bún thử nghiệm": 3,
        "Cơm thử nghiệm": 2,
        "Bánh mì thử nghiệm": 0,
    }


def test_a_reimport_updates_in_place_and_replaces_shifts(connection: Connection) -> None:
    write_catalog(connection, [FIRST])
    changed = replace(
        FIRST,
        shifts=(Shift(840, 180),),
        dishes=(replace(FIRST.dishes[0], price_min=45000, price_max=None), FIRST.dishes[1]),
    )

    counts = write_catalog(connection, [changed])

    assert (counts.restaurants_added, counts.restaurants_updated) == (0, 1)
    assert (counts.dishes_added, counts.dishes_updated) == (0, 2)
    assert shift_state(connection) == [(840, 180)]
    prices = connection.execute(
        select(dishes.c.price_min, dishes.c.price_max).where(dishes.c.name == "Bún thử nghiệm")
    ).one()
    assert tuple(prices) == (45000, None)


def test_rows_missing_from_a_new_import_are_hidden_and_come_back(
    connection: Connection,
) -> None:
    write_catalog(connection, [FIRST, SECOND])
    without_second = replace(FIRST, dishes=FIRST.dishes[:1])

    counts = write_catalog(connection, [without_second])

    assert (counts.restaurants_hidden, counts.dishes_hidden) == (1, 2)
    assert restaurant_state(connection)["quan-thu-nghiem-02"][3] is True
    assert dish_state(connection) == {
        "Bún thử nghiệm": False,
        "Cơm thử nghiệm": True,
        "Bánh mì thử nghiệm": True,
    }

    counts = write_catalog(connection, [FIRST, SECOND])

    assert (counts.restaurants_added, counts.restaurants_hidden, counts.dishes_added) == (0, 0, 0)
    assert all(not state[3] for state in restaurant_state(connection).values())
    assert not any(dish_state(connection).values())


def largest_statement(connection: Connection, items: Sequence[Restaurant]) -> int:
    counts: list[int] = []

    def record(
        _connection: Connection,
        _cursor: Any,
        _statement: str,
        parameters: Any,
        _context: Any,
        executemany: bool,
    ) -> None:
        counts.extend(len(each) for each in (parameters if executemany else [parameters]))

    event.listen(connection, "before_cursor_execute", record)
    try:
        write_catalog(connection, items)
    finally:
        event.remove(connection, "before_cursor_execute", record)
    return max(counts)


@pytest.mark.parametrize(
    "larger_file",
    [
        pytest.param(
            [
                replace(
                    FIRST,
                    dishes=tuple(
                        replace(FIRST.dishes[0], name=f"Món thử nghiệm {number}")
                        for number in range(50)
                    ),
                )
            ],
            id="50-dishes",
        ),
        pytest.param(
            [
                replace(FIRST, code=f"quan-thu-nghiem-{number:02}", dishes=())
                for number in range(1, 51)
            ],
            id="50-restaurants",
        ),
    ],
)
def test_a_larger_file_sends_no_larger_statement(
    connection: Connection, larger_file: list[Restaurant]
) -> None:
    smallest_file = [replace(FIRST, dishes=FIRST.dishes[:1])]

    allowed = largest_statement(connection, smallest_file)

    assert largest_statement(connection, larger_file) <= allowed


def test_a_workbook_round_trips_into_the_database(
    connection: Connection,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
) -> None:
    path = write_workbook(
        [
            header,
            make_row(),
            make_row(ma_quan="quan-thu-nghiem-02", lat=None, lng=None, gio_mo_cua="14:00-03:00"),
        ]
    )

    sheet = read_workbook(path)
    resolution = resolve_coordinates(sheet.restaurants, {}, RecordingGeocoder(None))
    counts = write_catalog(connection, resolution.restaurants)

    assert sheet.errors == ()
    assert (counts.restaurants_added, counts.dishes_added) == (2, 2)
    assert restaurant_state(connection)["quan-thu-nghiem-02"] == (None, None, True, False)
