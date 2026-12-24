import os
import select
import socket
import socketserver
import struct
import threading
from collections.abc import Iterator, Sequence
from contextlib import contextmanager
from pathlib import Path
from typing import Any

import pytest
from conftest import RowFactory, WorkbookWriter, run_alembic, run_module, use_database
from sqlalchemy import Connection, create_engine, text
from sqlalchemy.engine import make_url
from sqlalchemy.exc import OperationalError, ProgrammingError

from app import importer
from app.catalog import Restaurant
from app.db import get_engine
from app.repositories import catalog as catalog_repository
from app.repositories.catalog import WriteCounts
from app.services import catalog_import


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

    def __call__(self, address: str, ward: str) -> None:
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
    path = write_workbook([header, make_row(phuong="Quận 13"), make_row(chay="yes")])

    assert importer.main([str(path)]) == 1

    error = capsys.readouterr().err
    assert "row 2, phuong: must be one of the wards" in error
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


def seed_one_dish() -> None:
    with get_engine().begin() as connection:
        restaurant_id = connection.execute(
            text(
                "insert into restaurants (code, name, address, ward, style, hours_known) "
                "values ('quan-thu-nghiem-01', 'Quán', '1 Đường', 'Phường Xuân Hòa', "
                "'Bình dân', true) returning id"
            )
        ).scalar_one()
        connection.execute(
            text("insert into opening_shifts values (:restaurant_id, 360, 600)"),
            {"restaurant_id": restaurant_id},
        )
        connection.execute(
            text(
                "insert into dishes (restaurant_id, name, dish_type, vegetarian, spice_level) "
                "values (:restaurant_id, 'Bún thử nghiệm', 'Món nước', false, 3)"
            ),
            {"restaurant_id": restaurant_id},
        )


def catalog_rows_stored() -> list[list[tuple[object, ...]]]:
    queries = (
        "select * from restaurants order by id",
        "select * from opening_shifts order by restaurant_id, opens_min",
        "select * from dishes order by id",
    )
    with get_engine().connect() as connection:
        return [[tuple(row) for row in connection.execute(text(query))] for query in queries]


@pytest.mark.usefixtures("migrated_database")
def test_each_invalid_spice_level_is_printed_and_nothing_is_written(
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    capsys: pytest.CaptureFixture[str],
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    path = write_workbook(
        [header, *(make_row(do_cay=value) for value in (None, "cay", 1.5, -1, 4))]
    )

    assert importer.main([str(path), "--no-geocode"]) == 1

    assert capsys.readouterr().err.splitlines()[:-1] == [
        "row 2, do_cay: is required",
        "row 3, do_cay: must be a number",
        "row 4, do_cay: must be a whole number",
        "row 5, do_cay: must be between 0 and 3",
        "row 6, do_cay: must be between 0 and 3",
    ]
    assert catalog_rows_stored() == before


@pytest.mark.usefixtures("migrated_database")
def test_a_file_without_the_spice_level_column_is_refused(
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    capsys: pytest.CaptureFixture[str],
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    index = header.index("do_cay")
    path = write_workbook([row[:index] + row[index + 1 :] for row in (header, make_row())])

    assert importer.main([str(path), "--no-geocode"]) == 1

    assert "missing columns: do_cay" in capsys.readouterr().err
    assert catalog_rows_stored() == before


DISH_KEYS = (
    ("quan-thu-nghiem-01", "Bún thử nghiệm"),
    ("quan-thu-nghiem-01", "Cơm thử nghiệm"),
    ("quan-thu-nghiem-02", "Phở thử nghiệm"),
    ("quan-thu-nghiem-02", "Hủ tiếu thử nghiệm"),
)


def stored_levels() -> dict[tuple[str, str], int]:
    with get_engine().connect() as connection:
        rows = connection.execute(
            text(
                "select r.code, d.name, d.spice_level from dishes d "
                "join restaurants r on r.id = d.restaurant_id"
            )
        )
        return {(code, name): level for code, name, level in rows}


@pytest.mark.usefixtures("migrated_database")
@pytest.mark.parametrize("step", [1, -1], ids=["same order", "reversed order"])
def test_two_imports_at_once_each_write_all_or_nothing(
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    monkeypatch: pytest.MonkeyPatch,
    step: int,
) -> None:
    def rows(level: int, keys: Sequence[tuple[str, str]]) -> list[list[Any]]:
        return [header, *(make_row(ma_quan=c, ten_mon=n, do_cay=level) for c, n in keys)]

    paths = {
        "first": write_workbook(rows(1, DISH_KEYS)),
        "second": write_workbook(rows(2, DISH_KEYS[::step])),
    }
    levels = {"first": dict.fromkeys(DISH_KEYS, 1), "second": dict.fromkeys(DISH_KEYS, 2)}
    write_catalog = catalog_repository.write_catalog
    barrier = threading.Barrier(2, timeout=30)
    returned: list[str] = []
    exit_codes: dict[str, int] = {}

    def overlapping_write(connection: Connection, items: Sequence[Restaurant]) -> WriteCounts:
        barrier.wait()
        counts = write_catalog(connection, items)
        returned.append(threading.current_thread().name)
        return counts

    def run(name: str) -> None:
        try:
            exit_codes[name] = importer.main([str(paths[name]), "--no-geocode"])
        except OperationalError:
            pass

    monkeypatch.setattr(catalog_repository, "write_catalog", overlapping_write)
    threads = [threading.Thread(target=run, args=(name,), name=name) for name in paths]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join(timeout=60)

    committed = [name for name in returned if exit_codes.get(name) == 0]
    assert committed
    assert stored_levels() == levels[committed[-1]]


def test_an_import_blocked_by_a_lock_writes_nothing(
    migrated_database: str,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    path = write_workbook([header, make_row(ten_mon="Món mới"), make_row(do_cay=0)])
    holder = create_engine(migrated_database)
    with holder.begin() as connection:
        connection.execute(text("select id from dishes for update"))

        with pytest.raises(OperationalError):
            importer.main([str(path), "--no-geocode"])
    holder.dispose()

    assert catalog_rows_stored() == before


@pytest.mark.usefixtures("migrated_database")
def test_an_import_whose_query_is_refused_is_not_an_unavailable_database(
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    monkeypatch: pytest.MonkeyPatch,
    capsys: pytest.CaptureFixture[str],
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    path = write_workbook([header, make_row(ten_mon="Món mới"), make_row(do_cay=0)])
    write_catalog = catalog_repository.write_catalog
    dishes = catalog_repository.dishes

    def refused_write(connection: Connection, items: Sequence[Restaurant]) -> WriteCounts:
        counts = write_catalog(connection, items)
        connection.execute(dishes.select().where(dishes.c.id.in_(range(65_536))))
        return counts

    monkeypatch.setattr(catalog_repository, "write_catalog", refused_write)

    with pytest.raises(OperationalError, match="number of parameters must be between"):
        importer.main([str(path), "--no-geocode"])

    assert "database unavailable" not in capsys.readouterr().err
    assert catalog_rows_stored() == before


def test_an_import_into_an_older_database_fails(
    scratch_database: str,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
) -> None:
    assert run_alembic(scratch_database, "upgrade", "0002").returncode == 0
    path = write_workbook([header, make_row()])
    with use_database(scratch_database):
        with pytest.raises(ProgrammingError):
            importer.main([str(path), "--no-geocode"])
        assert catalog_rows_stored() == [[], [], []]


@pytest.mark.parametrize(
    "broken_parts",
    [
        {"host": "127.0.0.1", "port": 1},
        {"password": "wrong-password"},
        {"database": "no_such_database"},
    ],
    ids=["stopped", "wrong password", "missing database"],
)
def test_an_import_without_a_usable_database_fails(
    migrated_database: str,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    broken_parts: dict[str, Any],
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    path = write_workbook([header, make_row(do_cay=0)])
    broken = make_url(migrated_database).set(**broken_parts)

    completed = run_module(
        broken.render_as_string(hide_password=False), "app.importer", str(path), "--no-geocode"
    )

    assert completed.stderr == (
        "database unavailable: check that it is running and that DATABASE_URL is correct\n"
    )
    assert completed.stdout == ""
    assert completed.returncode == 3
    assert catalog_rows_stored() == before


@contextmanager
def server_connection(url: str) -> Iterator[Connection]:
    engine = create_engine(make_url(url).set(database="postgres"), isolation_level="AUTOCOMMIT")
    with engine.connect() as connection:
        yield connection
    engine.dispose()


def end_session(server: Connection, connection: Connection) -> None:
    pid = connection.execute(text("select pg_backend_pid()")).scalar_one()
    ended = server.execute(text("select pg_terminate_backend(:pid, 5000)"), {"pid": pid})
    assert ended.scalar_one() is True


@pytest.mark.parametrize("moment", ["read", "between", "write"])
def test_an_import_that_loses_the_database_writes_nothing(
    migrated_database: str,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    monkeypatch: pytest.MonkeyPatch,
    capsys: pytest.CaptureFixture[str],
    moment: str,
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    path = write_workbook([header, make_row(ten_mon="Món mới"), make_row(do_cay=0)])
    database = make_url(migrated_database).database
    stored_coordinates = catalog_repository.stored_coordinates
    resolve_coordinates = catalog_import.resolve_coordinates
    write_catalog = catalog_repository.write_catalog

    with server_connection(migrated_database) as server:

        def interrupted_read(connection: Connection) -> dict[str, tuple[float, float]]:
            end_session(server, connection)
            return stored_coordinates(connection)

        def interrupted_resolve(*args: Any) -> Any:
            server.execute(text(f'alter database "{database}" with allow_connections false'))
            server.execute(
                text(
                    "select pg_terminate_backend(pid, 5000) from pg_stat_activity "
                    "where datname = :database"
                ),
                {"database": database},
            )
            return resolve_coordinates(*args)

        def interrupted_write(connection: Connection, items: Sequence[Restaurant]) -> WriteCounts:
            write_catalog(connection, items)
            end_session(server, connection)
            return write_catalog(connection, items)

        if moment == "read":
            monkeypatch.setattr(catalog_repository, "stored_coordinates", interrupted_read)
        elif moment == "between":
            monkeypatch.setattr(catalog_import, "resolve_coordinates", interrupted_resolve)
        else:
            monkeypatch.setattr(catalog_repository, "write_catalog", interrupted_write)

        exit_code = importer.main([str(path), "--no-geocode"])
        server.execute(text(f'alter database "{database}" with allow_connections true'))

    captured = capsys.readouterr()
    assert captured.err == (
        "database unavailable: check that it is running and that DATABASE_URL is correct\n"
    )
    assert captured.out == ""
    assert exit_code == 3
    assert catalog_rows_stored() == before


class Pooler(socketserver.ThreadingTCPServer):
    daemon_threads = True

    def __init__(self, database: tuple[str, int]) -> None:
        super().__init__(("127.0.0.1", 0), PoolerSession)
        self.database = database
        self.database_lost = False


class PoolerSession(socketserver.BaseRequestHandler):
    server: Pooler

    def handle(self) -> None:
        with socket.create_connection(self.server.database) as database:
            targets = {self.request: database, database: self.request}
            while True:
                for source in select.select(list(targets), [], [])[0]:
                    data = source.recv(65536)
                    if not data:
                        return
                    if source is self.request and self.server.database_lost:
                        fields = b"SFATAL\0VFATAL\0CXX000\0Mdatabase connection lost\0\0"
                        source.sendall(b"E" + struct.pack("!i", len(fields) + 4) + fields)
                        return
                    targets[source].sendall(data)


@contextmanager
def running_pooler(url: str) -> Iterator[tuple[Pooler, str]]:
    database = make_url(url)
    assert database.host is not None
    with Pooler((database.host, database.port or 5432)) as pooler:
        threading.Thread(target=pooler.serve_forever, daemon=True).start()
        through_pooler = database.set(host="127.0.0.1", port=pooler.server_address[1])
        try:
            yield pooler, through_pooler.render_as_string(hide_password=False)
        finally:
            pooler.shutdown()


def test_an_import_whose_pooler_loses_the_database_writes_nothing(
    migrated_database: str,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
    monkeypatch: pytest.MonkeyPatch,
    capsys: pytest.CaptureFixture[str],
) -> None:
    seed_one_dish()
    before = catalog_rows_stored()
    path = write_workbook([header, make_row(ten_mon="Món mới"), make_row(do_cay=0)])
    write_catalog = catalog_repository.write_catalog

    with running_pooler(migrated_database) as (pooler, url), use_database(url):

        def interrupted_write(connection: Connection, items: Sequence[Restaurant]) -> WriteCounts:
            write_catalog(connection, items)
            pooler.database_lost = True
            return write_catalog(connection, items)

        monkeypatch.setattr(catalog_repository, "write_catalog", interrupted_write)
        exit_code = importer.main([str(path), "--no-geocode"])

    captured = capsys.readouterr()
    assert captured.err == (
        "database unavailable: check that it is running and that DATABASE_URL is correct\n"
    )
    assert captured.out == ""
    assert exit_code == 3
    assert catalog_rows_stored() == before


def test_an_invalid_file_is_reported_with_the_database_down(
    header: list[str], make_row: RowFactory, write_workbook: WorkbookWriter
) -> None:
    path = write_workbook([header, make_row(do_cay=4)])
    stopped = make_url(os.environ["DATABASE_URL"]).set(host="127.0.0.1", port=1)

    completed = run_module(
        stopped.render_as_string(hide_password=False), "app.importer", str(path), "--no-geocode"
    )

    assert completed.stderr.splitlines() == [
        "row 2, do_cay: must be between 0 and 3",
        "1 problems found. Nothing was imported.",
    ]
    assert completed.returncode == 1
