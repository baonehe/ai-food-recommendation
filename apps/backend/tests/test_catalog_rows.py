from collections.abc import Callable

import pytest

from app.catalog import Dish, Shift
from app.services.catalog_rows import RowError, parse_hours, parse_sheet

RowFactory = Callable[..., list[object]]


def errors_of(rows: list[list[object]]) -> list[tuple[int, str]]:
    return [(error.row, error.column) for error in parse_sheet(rows).errors]


def test_rows_with_the_same_code_form_one_restaurant(
    header: list[str], make_row: RowFactory
) -> None:
    sheet = parse_sheet(
        [
            header,
            make_row(),
            make_row(ten_mon="Hủ tiếu thử nghiệm", gia_min=35000, gia_max=None, chay="co"),
        ]
    )

    assert sheet.errors == ()
    [restaurant] = sheet.restaurants
    assert restaurant.code == "quan-thu-nghiem-01"
    assert (restaurant.ward, restaurant.old_district) == ("Phường Xuân Hòa", "Quận 3")
    assert (restaurant.lat, restaurant.lng) == (10.78, 106.69)
    assert restaurant.shifts == (Shift(360, 600), Shift(960, 1260))
    assert restaurant.note is None
    assert restaurant.dishes == (
        Dish("Bún thử nghiệm", "Món nước", False, 40000, 55000, 1),
        Dish("Hủ tiếu thử nghiệm", "Món nước", True, 35000, None, 1),
    )


def test_numbers_written_as_text_are_read(header: list[str], make_row: RowFactory) -> None:
    sheet = parse_sheet([header, make_row(lat="10.78", lng="106.69", gia_min="40000")])

    assert sheet.errors == ()
    assert sheet.restaurants[0].dishes[0].price_min == 40000


@pytest.mark.parametrize(("value", "level"), [(0, 0), (3, 3), ("2", 2), (2.0, 2)])
def test_a_spice_level_is_read_as_a_whole_number(
    header: list[str], make_row: RowFactory, value: object, level: int
) -> None:
    sheet = parse_sheet([header, make_row(do_cay=value)])

    assert sheet.errors == ()
    stored = sheet.restaurants[0].dishes[0].spice_level
    assert (stored, type(stored)) == (level, int)


def test_a_boolean_spice_level_is_refused(header: list[str], make_row: RowFactory) -> None:
    errors = parse_sheet([header, make_row(do_cay=True)]).errors

    assert errors == (RowError(2, "do_cay", "must be a number"),)


def test_empty_hours_and_prices_mean_unknown(header: list[str], make_row: RowFactory) -> None:
    sheet = parse_sheet(
        [header, make_row(gio_mo_cua=None, gia_min=None, gia_max=None, quan_cu=None)]
    )

    assert sheet.errors == ()
    restaurant = sheet.restaurants[0]
    assert restaurant.shifts is None
    assert restaurant.old_district is None
    assert (restaurant.dishes[0].price_min, restaurant.dishes[0].price_max) == (None, None)


def test_blank_rows_are_skipped(header: list[str], make_row: RowFactory) -> None:
    sheet = parse_sheet([header, [None] * len(header), make_row(), ["", " "]])

    assert sheet.errors == ()
    assert len(sheet.restaurants) == 1


@pytest.mark.parametrize(
    ("text", "shifts"),
    [
        ("14:00-03:00", (Shift(840, 180),)),
        ("18:00-00:00", (Shift(1080, 1440),)),
        ("00:00-24:00", (Shift(0, 1440),)),
        ("16:00-21:00 | 06:00-10:00", (Shift(360, 600), Shift(960, 1260))),
        ("06:00 - 10:00", (Shift(360, 600),)),
        ("", None),
    ],
)
def test_parse_hours_reads_shifts(text: str, shifts: tuple[Shift, ...] | None) -> None:
    assert parse_hours(text) == shifts


@pytest.mark.parametrize(
    "text",
    [
        "7h-11h",
        "6:00-10:00",
        "25:00-26:00",
        "08:60-10:00",
        "24:30-01:00",
        "08:00-08:00",
        "07:00-10:00 | 07:00-11:00",
        "07:00-10:00,16:00-21:00",
        "Sáng sớm",
    ],
)
def test_parse_hours_rejects_other_formats(text: str) -> None:
    with pytest.raises(ValueError):
        parse_hours(text)


@pytest.mark.parametrize(
    ("overrides", "column"),
    [
        ({"ma_quan": "Quán Thử"}, "ma_quan"),
        ({"ma_quan": "quan--thu"}, "ma_quan"),
        ({"ten_quan": " "}, "ten_quan"),
        ({"dia_chi": None}, "dia_chi"),
        ({"phuong": "Phường 13"}, "phuong"),
        ({"phuong": "Quận 3"}, "phuong"),
        ({"phuong": None}, "phuong"),
        ({"quan_cu": "Quận 13"}, "quan_cu"),
        ({"lat": None}, "lat"),
        ({"lng": None}, "lng"),
        ({"lat": 21.03, "lng": 105.85}, "lat"),
        ({"lat": "bắc"}, "lat"),
        ({"gio_mo_cua": "7h-11h"}, "gio_mo_cua"),
        ({"ten_mon": None}, "ten_mon"),
        ({"loai_mon": "Nhậu nhẹt"}, "loai_mon"),
        ({"kieu_quan": "Sang choảnh"}, "kieu_quan"),
        ({"gia_min": 25}, "gia_min"),
        ({"gia_min": 45000.5}, "gia_min"),
        ({"gia_min": "45k"}, "gia_min"),
        ({"gia_min": True}, "gia_min"),
        ({"gia_min": None, "gia_max": 50000}, "gia_max"),
        ({"gia_min": 60000, "gia_max": 50000}, "gia_max"),
        ({"chay": "Có"}, "chay"),
        ({"ghi_chu": "x" * 2001}, "ghi_chu"),
    ],
)
def test_an_invalid_cell_is_reported_with_its_row_and_column(
    header: list[str], make_row: RowFactory, overrides: dict[str, object], column: str
) -> None:
    second = make_row(**{"ten_mon": "Món khác", **overrides})

    assert errors_of([header, make_row(), second]) == [(3, column)]


def test_every_invalid_row_is_reported(header: list[str], make_row: RowFactory) -> None:
    errors = errors_of(
        [
            header,
            make_row(phuong="Quận 13"),
            make_row(ma_quan="quan-thu-nghiem-02"),
            make_row(ma_quan="quan-thu-nghiem-03", chay="yes", gia_min=10),
        ]
    )

    assert errors == [(2, "phuong"), (4, "chay"), (4, "gia_min")]


def test_restaurant_fields_must_match_across_rows_of_one_code(
    header: list[str], make_row: RowFactory
) -> None:
    errors = parse_sheet(
        [header, make_row(), make_row(ten_mon="Món khác", dia_chi="2 Đường Khác")]
    ).errors

    assert errors == (RowError(3, "dia_chi", "differs from row 2 for the same ma_quan"),)


def test_a_dish_cannot_repeat_within_a_restaurant(header: list[str], make_row: RowFactory) -> None:
    errors = parse_sheet([header, make_row(), make_row(ten_mon="BÚN THỬ NGHIỆM")]).errors

    assert errors == (RowError(3, "ten_mon", "repeats row 2 for the same ma_quan"),)


def test_the_same_dish_name_may_appear_at_two_restaurants(
    header: list[str], make_row: RowFactory
) -> None:
    sheet = parse_sheet([header, make_row(), make_row(ma_quan="quan-thu-nghiem-02")])

    assert sheet.errors == ()
    assert len(sheet.restaurants) == 2


def test_a_header_with_missing_or_unknown_columns_is_rejected(header: list[str]) -> None:
    broken = [name for name in header if name != "chay"] + ["gia"]

    sheet = parse_sheet([broken])

    assert sheet.restaurants == ()
    assert sheet.errors == (
        RowError(1, "", "missing columns: chay"),
        RowError(1, "", "unknown columns: gia"),
    )


def test_a_sheet_without_data_rows_is_rejected(header: list[str]) -> None:
    assert parse_sheet([header]).errors == (RowError(1, "", "the sheet has no data rows"),)
    assert parse_sheet([]).errors == (RowError(1, "", "the sheet is empty"),)
