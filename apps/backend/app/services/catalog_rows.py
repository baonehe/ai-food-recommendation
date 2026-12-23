import math
import re
from collections.abc import Callable, Iterable, Mapping, Sequence
from dataclasses import dataclass, field, fields
from typing import TypeVar

from app.areas import OLD_DISTRICTS, WARDS
from app.catalog import (
    DISH_TYPES,
    RESTAURANT_STYLES,
    Dish,
    Restaurant,
    Shift,
    in_city,
)

COLUMNS: tuple[str, ...] = (
    "ma_quan",
    "ten_quan",
    "dia_chi",
    "phuong",
    "quan_cu",
    "lat",
    "lng",
    "gio_mo_cua",
    "ten_mon",
    "loai_mon",
    "kieu_quan",
    "gia_min",
    "gia_max",
    "chay",
    "do_cay",
    "ghi_chu",
)

CODE_PATTERN = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
SHIFT_PATTERN = re.compile(r"(\d{2}):(\d{2})\s*-\s*(\d{2}):(\d{2})")
MIN_PRICE = 1_000
MAX_PRICE = 10_000_000
MAX_SPICE_LEVEL = 3

T = TypeVar("T")


@dataclass(frozen=True)
class RowError:
    row: int
    column: str
    message: str


@dataclass(frozen=True)
class ParsedSheet:
    restaurants: tuple[Restaurant, ...]
    errors: tuple[RowError, ...]


@dataclass(frozen=True)
class _RestaurantFields:
    ten_quan: str
    dia_chi: str
    phuong: str
    quan_cu: str | None
    lat: float | None
    lng: float | None
    gio_mo_cua: tuple[Shift, ...] | None
    kieu_quan: str
    ghi_chu: str | None


@dataclass
class _Group:
    first_row: int
    restaurant: _RestaurantFields
    code: str
    dishes: list[Dish] = field(default_factory=list)
    dish_rows: dict[str, int] = field(default_factory=dict)


def is_blank(value: object) -> bool:
    return value is None or (isinstance(value, str) and not value.strip())


def text_of(value: object) -> str:
    if value is None:
        return ""
    if isinstance(value, bool):
        raise ValueError("must be text")
    if isinstance(value, str):
        return value.strip()
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float) and value.is_integer():
        return str(int(value))
    raise ValueError("must be text")


def required_text(max_length: int) -> Callable[[object], str]:
    def parse(value: object) -> str:
        result = text_of(value)
        if not result:
            raise ValueError("is required")
        if len(result) > max_length:
            raise ValueError(f"is longer than {max_length} characters")
        return result

    return parse


def optional_text(max_length: int) -> Callable[[object], str | None]:
    def parse(value: object) -> str | None:
        result = text_of(value)
        if len(result) > max_length:
            raise ValueError(f"is longer than {max_length} characters")
        return result or None

    return parse


def choice(options: tuple[str, ...], label: str) -> Callable[[object], str]:
    def parse(value: object) -> str:
        result = text_of(value)
        if result not in options:
            raise ValueError(f"must be one of the {label}, got {result!r}")
        return result

    return parse


def optional_choice(options: tuple[str, ...], label: str) -> Callable[[object], str | None]:
    def parse(value: object) -> str | None:
        if is_blank(value):
            return None
        return choice(options, label)(value)

    return parse


def code_of(value: object) -> str:
    result = required_text(120)(value)
    if CODE_PATTERN.fullmatch(result) is None:
        raise ValueError("must be lowercase letters and digits joined by single hyphens")
    return result


def number_of(value: object) -> float | None:
    if is_blank(value):
        return None
    if isinstance(value, bool):
        raise ValueError("must be a number")
    if isinstance(value, int | float):
        result = float(value)
    elif isinstance(value, str):
        try:
            result = float(value.strip())
        except ValueError:
            raise ValueError("must be a number") from None
    else:
        raise ValueError("must be a number")
    if not math.isfinite(result):
        raise ValueError("must be a number")
    return result


def price_of(value: object) -> int | None:
    result = number_of(value)
    if result is None:
        return None
    if not result.is_integer():
        raise ValueError("must be a whole number of VND")
    if not MIN_PRICE <= result <= MAX_PRICE:
        raise ValueError(f"must be between {MIN_PRICE} and {MAX_PRICE} VND")
    return int(result)


def spice_level_of(value: object) -> int:
    result = number_of(value)
    if result is None:
        raise ValueError("is required")
    if not result.is_integer():
        raise ValueError("must be a whole number")
    if not 0 <= result <= MAX_SPICE_LEVEL:
        raise ValueError(f"must be between 0 and {MAX_SPICE_LEVEL}")
    return int(result)


def vegetarian_of(value: object) -> bool:
    result = text_of(value)
    if result not in ("co", "khong"):
        raise ValueError(f"must be co or khong, got {result!r}")
    return result == "co"


def parse_hours(value: str) -> tuple[Shift, ...] | None:
    if not value:
        return None
    shifts: list[Shift] = []
    for part in value.split("|"):
        shift = part.strip()
        match = SHIFT_PATTERN.fullmatch(shift)
        if match is None:
            raise ValueError('must be "HH:MM-HH:MM", with shifts joined by " | "')
        opens_hour, opens_minute, closes_hour, closes_minute = (int(g) for g in match.groups())
        if (
            opens_hour > 23
            or opens_minute > 59
            or closes_hour > 24
            or closes_minute > 59
            or (closes_hour == 24 and closes_minute != 0)
        ):
            raise ValueError(f"{shift} is not a valid time range")
        opens = opens_hour * 60 + opens_minute
        closes = closes_hour * 60 + closes_minute or 1440
        if closes == opens:
            raise ValueError(f"{shift} opens and closes at the same time")
        shifts.append(Shift(opens_min=opens, closes_min=closes))
    opening_times = [shift.opens_min for shift in shifts]
    if len(set(opening_times)) != len(opening_times):
        raise ValueError("two shifts open at the same time")
    return tuple(sorted(shifts, key=lambda shift: shift.opens_min))


def hours_of(value: object) -> tuple[Shift, ...] | None:
    return parse_hours(text_of(value))


class _RowReader:
    def __init__(self, row: int, values: Mapping[str, object]) -> None:
        self.row = row
        self.values = values
        self.errors: list[RowError] = []

    def read(self, column: str, parse: Callable[[object], T], default: T) -> T:
        try:
            return parse(self.values[column])
        except ValueError as error:
            self.add(column, str(error))
            return default

    def add(self, column: str, message: str) -> None:
        self.errors.append(RowError(row=self.row, column=column, message=message))


def read_header(header: Sequence[object]) -> tuple[list[str], list[RowError]]:
    names = [text_of(cell) if isinstance(cell, str) else "" for cell in header]
    while names and not names[-1]:
        names.pop()
    errors: list[RowError] = []
    missing = [column for column in COLUMNS if column not in names]
    if missing:
        errors.append(RowError(1, "", f"missing columns: {', '.join(missing)}"))
    unknown = [name or "(blank)" for name in names if name not in COLUMNS]
    if unknown:
        errors.append(RowError(1, "", f"unknown columns: {', '.join(unknown)}"))
    repeated = sorted({name for name in names if name and names.count(name) > 1})
    if repeated:
        errors.append(RowError(1, "", f"repeated columns: {', '.join(repeated)}"))
    return names, errors


def _read_row(reader: _RowReader) -> tuple[str, _RestaurantFields, Dish] | None:
    code = reader.read("ma_quan", code_of, "")
    restaurant = _RestaurantFields(
        ten_quan=reader.read("ten_quan", required_text(200), ""),
        dia_chi=reader.read("dia_chi", required_text(300), ""),
        phuong=reader.read("phuong", choice(WARDS, "wards in app/areas.py"), ""),
        quan_cu=reader.read(
            "quan_cu", optional_choice(OLD_DISTRICTS, "old districts in app/areas.py"), None
        ),
        lat=reader.read("lat", number_of, None),
        lng=reader.read("lng", number_of, None),
        gio_mo_cua=reader.read("gio_mo_cua", hours_of, None),
        kieu_quan=reader.read("kieu_quan", choice(RESTAURANT_STYLES, "restaurant styles"), ""),
        ghi_chu=reader.read("ghi_chu", optional_text(2000), None),
    )
    dish = Dish(
        name=reader.read("ten_mon", required_text(200), ""),
        dish_type=reader.read("loai_mon", choice(DISH_TYPES, "dish types"), ""),
        vegetarian=reader.read("chay", vegetarian_of, False),
        price_min=reader.read("gia_min", price_of, None),
        price_max=reader.read("gia_max", price_of, None),
        spice_level=reader.read("do_cay", spice_level_of, 0),
    )
    _check_coordinates(reader, restaurant)
    _check_prices(reader, dish)
    if reader.errors:
        return None
    return code, restaurant, dish


def _check_coordinates(reader: _RowReader, restaurant: _RestaurantFields) -> None:
    lat_blank = is_blank(reader.values["lat"])
    lng_blank = is_blank(reader.values["lng"])
    if lat_blank != lng_blank:
        reader.add("lng" if lng_blank else "lat", "lat and lng must both be filled or both empty")
    elif restaurant.lat is not None and restaurant.lng is not None:
        if not in_city(restaurant.lat, restaurant.lng):
            reader.add("lat", "lat and lng are outside Ho Chi Minh City")


def _check_prices(reader: _RowReader, dish: Dish) -> None:
    if dish.price_max is not None and is_blank(reader.values["gia_min"]):
        reader.add("gia_max", "needs gia_min")
    elif (
        dish.price_min is not None
        and dish.price_max is not None
        and dish.price_max < dish.price_min
    ):
        reader.add("gia_max", "is lower than gia_min")


def _first_difference(left: _RestaurantFields, right: _RestaurantFields) -> str | None:
    for item in fields(_RestaurantFields):
        if getattr(left, item.name) != getattr(right, item.name):
            return item.name
    return None


def parse_sheet(rows: Iterable[Sequence[object]]) -> ParsedSheet:
    iterator = iter(rows)
    header = next(iterator, None)
    if header is None:
        return ParsedSheet((), (RowError(1, "", "the sheet is empty"),))
    names, errors = read_header(header)
    if errors:
        return ParsedSheet((), tuple(errors))
    groups: dict[str, _Group] = {}
    data_rows = 0
    for row_number, row in enumerate(iterator, start=2):
        values = {
            name: row[index] if index < len(row) else None for index, name in enumerate(names)
        }
        if all(is_blank(value) for value in values.values()):
            continue
        data_rows += 1
        reader = _RowReader(row_number, values)
        parsed = _read_row(reader)
        errors.extend(reader.errors)
        if parsed is None:
            continue
        code, restaurant, dish = parsed
        group = groups.get(code)
        if group is None:
            group = _Group(first_row=row_number, restaurant=restaurant, code=code)
            groups[code] = group
        else:
            column = _first_difference(group.restaurant, restaurant)
            if column is not None:
                errors.append(
                    RowError(
                        row_number,
                        column,
                        f"differs from row {group.first_row} for the same ma_quan",
                    )
                )
                continue
        key = dish.name.casefold()
        if key in group.dish_rows:
            errors.append(
                RowError(
                    row_number,
                    "ten_mon",
                    f"repeats row {group.dish_rows[key]} for the same ma_quan",
                )
            )
            continue
        group.dish_rows[key] = row_number
        group.dishes.append(dish)
    if data_rows == 0:
        errors.append(RowError(1, "", "the sheet has no data rows"))
    restaurants = tuple(
        Restaurant(
            code=group.code,
            name=group.restaurant.ten_quan,
            address=group.restaurant.dia_chi,
            ward=group.restaurant.phuong,
            old_district=group.restaurant.quan_cu,
            lat=group.restaurant.lat,
            lng=group.restaurant.lng,
            shifts=group.restaurant.gio_mo_cua,
            style=group.restaurant.kieu_quan,
            note=group.restaurant.ghi_chu,
            dishes=tuple(group.dishes),
        )
        for group in groups.values()
    )
    return ParsedSheet(restaurants, tuple(errors))
