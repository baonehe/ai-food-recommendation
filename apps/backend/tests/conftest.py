from collections.abc import Callable, Sequence
from pathlib import Path
from typing import Any

import pytest
from openpyxl import Workbook

from app.services.catalog_rows import COLUMNS

VALID_ROW: dict[str, Any] = {
    "ma_quan": "quan-thu-nghiem-01",
    "ten_quan": "Quán Thử Nghiệm 01",
    "dia_chi": "1 Đường Thử Nghiệm, Phường 1",
    "phuong": "Phường Xuân Hòa",
    "quan_cu": "Quận 3",
    "lat": 10.78,
    "lng": 106.69,
    "gio_mo_cua": "06:00-10:00 | 16:00-21:00",
    "ten_mon": "Bún thử nghiệm",
    "loai_mon": "Món nước",
    "kieu_quan": "Bình dân",
    "gia_min": 40000,
    "gia_max": 55000,
    "chay": "khong",
    "ghi_chu": None,
}

RowFactory = Callable[..., list[Any]]
WorkbookWriter = Callable[[Sequence[Sequence[Any]]], Path]


def build_row(**overrides: Any) -> list[Any]:
    values = {**VALID_ROW, **overrides}
    return [values[column] for column in COLUMNS]


@pytest.fixture
def make_row() -> RowFactory:
    return build_row


@pytest.fixture
def header() -> list[str]:
    return list(COLUMNS)


@pytest.fixture
def write_workbook(tmp_path: Path) -> WorkbookWriter:
    def write(rows: Sequence[Sequence[Any]]) -> Path:
        workbook = Workbook()
        sheet = workbook.active
        assert sheet is not None
        for row in rows:
            sheet.append(list(row))
        path = tmp_path / "catalog.xlsx"
        workbook.save(path)
        return path

    return write
