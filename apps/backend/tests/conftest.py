import os
import subprocess
import sys
from collections.abc import Callable, Iterator, Sequence
from contextlib import contextmanager
from pathlib import Path
from typing import Any
from uuid import uuid4

import pytest
from openpyxl import Workbook
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

from app.db import get_engine
from app.services.catalog_rows import COLUMNS

BACKEND_DIR = Path(__file__).resolve().parents[1]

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
    "do_cay": 1,
    "ghi_chu": None,
}

RowFactory = Callable[..., list[Any]]
WorkbookWriter = Callable[[Sequence[Sequence[Any]]], Path]


def build_row(**overrides: Any) -> list[Any]:
    values = {**VALID_ROW, **overrides}
    return [values[column] for column in COLUMNS]


def run_module(url: str, module: str, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, "-m", module, *args],
        cwd=BACKEND_DIR,
        env={**os.environ, "DATABASE_URL": url},
        capture_output=True,
        text=True,
        timeout=60,
    )


def run_alembic(url: str, *args: str) -> subprocess.CompletedProcess[str]:
    return run_module(url, "alembic", *args)


@contextmanager
def use_database(url: str) -> Iterator[None]:
    try:
        with pytest.MonkeyPatch.context() as patch:
            patch.setenv("DATABASE_URL", url)
            get_engine.cache_clear()
            try:
                yield
            finally:
                get_engine().dispose()
    finally:
        get_engine.cache_clear()


@pytest.fixture
def scratch_database() -> Iterator[str]:
    server = make_url(os.environ["DATABASE_URL"])
    name = f"test_{uuid4().hex}"
    admin = create_engine(server, isolation_level="AUTOCOMMIT")
    with admin.connect() as connection:
        connection.execute(text(f'create database "{name}"'))
    try:
        yield server.set(database=name).render_as_string(hide_password=False)
    finally:
        with admin.connect() as connection:
            connection.execute(text(f'drop database "{name}" with (force)'))
        admin.dispose()


@pytest.fixture
def migrated_database(scratch_database: str) -> Iterator[str]:
    completed = run_alembic(scratch_database, "upgrade", "head")
    assert completed.returncode == 0, completed.stderr
    with use_database(scratch_database):
        yield scratch_database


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
        path = tmp_path / f"catalog-{uuid4().hex}.xlsx"
        workbook.save(path)
        return path

    return write
