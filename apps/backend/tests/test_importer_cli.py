from collections.abc import Callable, Iterator, Sequence
from contextlib import contextmanager
from pathlib import Path
from typing import Any

import pytest

from app import importer
from app.catalog import Restaurant
from app.repositories import catalog as catalog_repository
from app.repositories.catalog import WriteCounts

RowFactory = Callable[..., list[Any]]
WorkbookWriter = Callable[[Sequence[Sequence[Any]]], Path]


class FakeEngine:
    @contextmanager
    def connect(self) -> Iterator[str]:
        yield "read"

    @contextmanager
    def begin(self) -> Iterator[str]:
        yield "write"


class FakeGeocoder:
    agents: list[str] = []

    def __init__(self, user_agent: str) -> None:
        FakeGeocoder.agents.append(user_agent)

    def __call__(self, address: str, district: str) -> None:
        return None


@pytest.fixture
def written(monkeypatch: pytest.MonkeyPatch) -> list[Restaurant]:
    saved: list[Restaurant] = []

    def write_catalog(connection: str, items: Sequence[Restaurant]) -> WriteCounts:
        assert connection == "write"
        saved.extend(items)
        return WriteCounts(len(items), 0, 0, 1, 0, 0)

    monkeypatch.setattr(importer, "get_engine", FakeEngine)
    monkeypatch.setattr(catalog_repository, "stored_coordinates", lambda connection: {})
    monkeypatch.setattr(catalog_repository, "write_catalog", write_catalog)
    return saved


def test_an_invalid_file_imports_nothing(
    written: list[Restaurant],
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    capsys: pytest.CaptureFixture[str],
) -> None:
    path = write_workbook([header, make_row(quan="Quận 13"), make_row(chay="yes")])

    assert importer.main([str(path)]) == 1

    error = capsys.readouterr().err
    assert "row 2, quan: must be one of the districts" in error
    assert "row 3, chay: must be co or khong" in error
    assert "Nothing was imported." in error
    assert written == []


def test_a_file_that_is_not_a_workbook_is_refused(
    written: list[Restaurant], tmp_path: Path, capsys: pytest.CaptureFixture[str]
) -> None:
    path = tmp_path / "catalog.xlsx"
    path.write_text("ma_quan,ten_quan\n")

    assert importer.main([str(path)]) == 2
    assert f"cannot read {path}" in capsys.readouterr().err
    assert written == []


def test_a_valid_file_is_written_and_reported(
    written: list[Restaurant],
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    capsys: pytest.CaptureFixture[str],
) -> None:
    path = write_workbook([header, make_row(lat=None, lng=None)])

    assert importer.main([str(path), "--no-geocode"]) == 0

    assert [item.code for item in written] == ["quan-thu-nghiem-01"]
    output = capsys.readouterr().out
    assert "restaurants: 1 added, 0 updated, 0 hidden" in output
    assert "coordinates: 0 geocoded, 1 without coordinates (geocoding skipped)" in output
    assert "no coordinates: quan-thu-nghiem-01" in output


def test_geocoding_uses_the_configured_user_agent(
    written: list[Restaurant],
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    FakeGeocoder.agents = []
    monkeypatch.setattr(importer, "NominatimGeocoder", FakeGeocoder)
    monkeypatch.setenv("NOMINATIM_USER_AGENT", "custom-agent/2")
    path = write_workbook([header, make_row(lat=None, lng=None)])

    assert importer.main([str(path)]) == 0
    assert FakeGeocoder.agents == ["custom-agent/2"]
