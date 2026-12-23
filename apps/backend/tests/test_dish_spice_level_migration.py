import json
import subprocess
import time
import unicodedata
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pytest
from conftest import BACKEND_DIR, run_alembic
from sqlalchemy import Engine, create_engine, text
from sqlalchemy.exc import IntegrityError

from app.db import get_engine

UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"
EXPECTED_LEVELS = {
    "Mì cay": 2,
    "MÌ CAY": 2,
    "Lẩu (cay)": 2,
    unicodedata.normalize("NFC", "Gà xào ớt"): 2,
    unicodedata.normalize("NFD", "Gà xào ớt"): 2,
    "Mì không cay": 2,
    "Trái cây": 0,
    "Phở bò": 0,
    "GÀ XÀO ỚT": 2,
    "Mì-cay-tê": 2,
    "cay_1": 2,
    "Cayenne": 0,
    "Cay2": 0,
    "Cá cày": 0,
}


@pytest.fixture
def old_database(scratch_database: str) -> Iterator[Engine]:
    completed = run_alembic(scratch_database, "upgrade", "0002")
    assert completed.returncode == 0, completed.stderr
    engine = create_engine(scratch_database)
    with engine.begin() as connection:
        for code, hidden in (("quan-01", False), ("quan-02", True)):
            restaurant_id = connection.execute(
                text(
                    "insert into restaurants "
                    "(code, name, address, ward, style, hours_known, hidden) "
                    "values (:code, 'Quán', '1 Đường', 'Phường Xuân Hòa', 'Bình dân', false, "
                    ":hidden) returning id"
                ),
                {"code": code, "hidden": hidden},
            ).scalar_one()
            connection.execute(
                text(
                    "insert into dishes "
                    "(restaurant_id, name, dish_type, vegetarian, price_min, price_max, hidden) "
                    "values (:restaurant_id, :name, 'Món nước', false, 30000, 40000, :hidden)"
                ),
                [
                    {"restaurant_id": restaurant_id, "name": name, "hidden": hidden}
                    for name in EXPECTED_LEVELS
                ],
            )
    yield engine
    engine.dispose()


def url_of(engine: Engine) -> str:
    return engine.url.render_as_string(hide_password=False)


def levels_by_name(engine: Engine) -> list[tuple[str, bool, int]]:
    with engine.connect() as connection:
        rows = connection.execute(text("select name, hidden, spice_level from dishes"))
        return sorted((name, hidden, level) for name, hidden, level in rows)


def expected_levels() -> list[tuple[str, bool, int]]:
    return sorted(
        (name, hidden, level) for name, level in EXPECTED_LEVELS.items() for hidden in (False, True)
    )


def old_columns(engine: Engine) -> list[tuple[object, ...]]:
    with engine.connect() as connection:
        rows = connection.execute(
            text(
                "select id, restaurant_id, name, dish_type, vegetarian, price_min, price_max, "
                "hidden from dishes order by id"
            )
        )
        return [tuple(row) for row in rows]


def database_state(engine: Engine) -> list[list[tuple[object, ...]]]:
    queries = (
        "select version_num from alembic_version",
        "select column_name, data_type, is_nullable, column_default "
        "from information_schema.columns where table_name = 'dishes' order by ordinal_position",
        "select conname, pg_get_constraintdef(oid) from pg_constraint "
        "where conrelid = 'dishes'::regclass order by conname",
        "select * from dishes order by id",
    )
    with engine.connect() as connection:
        return [[tuple(row) for row in connection.execute(text(query))] for query in queries]


def test_stored_dishes_get_the_level_of_the_matching_rule(old_database: Engine) -> None:
    before = old_columns(old_database)

    completed = run_alembic(url_of(old_database), "upgrade", "0003")

    assert completed.returncode == 0, completed.stderr
    assert levels_by_name(old_database) == expected_levels()
    assert old_columns(old_database) == before


def test_a_failed_migration_changes_nothing(old_database: Engine) -> None:
    with old_database.begin() as connection:
        connection.execute(
            text(
                "create function refuse() returns trigger language plpgsql "
                "as $$ begin raise exception 'refused'; end $$"
            )
        )
        connection.execute(
            text(
                "create trigger refuse_dish_update before update on dishes "
                "for each statement execute function refuse()"
            )
        )
    before = database_state(old_database)

    completed = run_alembic(url_of(old_database), "upgrade", "0003")

    assert completed.returncode != 0
    assert "refused" in completed.stderr
    assert database_state(old_database) == before

    with old_database.begin() as connection:
        connection.execute(text("drop trigger refuse_dish_update on dishes"))
    completed = run_alembic(url_of(old_database), "upgrade", "0003")

    assert completed.returncode == 0, completed.stderr
    assert levels_by_name(old_database) == expected_levels()


def test_an_unreachable_database_fails_the_migration() -> None:
    assert run_alembic(UNREACHABLE_URL, "upgrade", "0003").returncode != 0


def waiting_sessions(engine: Engine) -> int:
    with engine.connect() as connection:
        return connection.execute(
            text(
                "select count(*) from pg_stat_activity "
                "where datname = current_database() and wait_event_type = 'Lock'"
            )
        ).scalar_one()


def test_two_migrations_at_once_fill_the_levels_once(old_database: Engine) -> None:
    url = url_of(old_database)
    with ThreadPoolExecutor(max_workers=2) as pool:
        with old_database.begin() as holder:
            holder.execute(text("lock table dishes in access exclusive mode"))
            runs = [pool.submit(run_alembic, url, "upgrade", "0003") for _ in range(2)]
            deadline = time.monotonic() + 30
            while waiting_sessions(old_database) < 2:
                assert time.monotonic() < deadline
                time.sleep(0.1)
        results = [run.result() for run in runs]

    assert sorted(result.returncode != 0 for result in results) == [False, True]
    assert levels_by_name(old_database) == expected_levels()
    before = database_state(old_database)
    completed = run_alembic(url, "upgrade", "0003")
    assert completed.returncode == 0, completed.stderr
    assert database_state(old_database) == before


@pytest.mark.parametrize(("alembic_exit", "server_starts"), [(1, False), (0, True)])
def test_the_backend_starts_only_after_the_migration_succeeds(
    tmp_path: Path, alembic_exit: int, server_starts: bool
) -> None:
    lines = (BACKEND_DIR / "Dockerfile").read_text().splitlines()
    [instruction] = [line for line in lines if line.startswith("CMD ")]
    shell, flag, command = json.loads(instruction.removeprefix("CMD "))
    command = command.replace("/opt/venv/bin/", f"{tmp_path}/")
    assert "/opt/venv" not in command
    marker = tmp_path / "started"
    for name, body in (("alembic", f"exit {alembic_exit}"), ("uvicorn", f"touch {marker}")):
        stub = tmp_path / name
        stub.write_text(f"#!/bin/sh\n{body}\n")
        stub.chmod(0o755)

    subprocess.run([shell, flag, command], cwd=tmp_path, timeout=10)

    assert marker.exists() is server_starts


def test_an_empty_database_upgrades(scratch_database: str) -> None:
    assert run_alembic(scratch_database, "upgrade", "0002").returncode == 0

    completed = run_alembic(scratch_database, "upgrade", "0003")

    assert completed.returncode == 0, completed.stderr
    engine = create_engine(scratch_database)
    with engine.connect() as connection:
        revision = connection.execute(text("select version_num from alembic_version")).scalar_one()
    engine.dispose()
    assert revision == "0003"


@pytest.mark.usefixtures("migrated_database")
def test_the_database_rejects_an_invalid_or_missing_level() -> None:
    engine = get_engine()
    with engine.begin() as connection:
        restaurant_id = connection.execute(
            text(
                "insert into restaurants (code, name, address, ward, style, hours_known) "
                "values ('quan-01', 'Quán', '1 Đường', 'Phường Xuân Hòa', 'Bình dân', false) "
                "returning id"
            )
        ).scalar_one()
        connection.execute(
            text(
                "insert into dishes (restaurant_id, name, dish_type, vegetarian, spice_level) "
                "values (:restaurant_id, 'Bún', 'Món nước', false, 1)"
            ),
            {"restaurant_id": restaurant_id},
        )

    for level in (-1, 4, None):
        with pytest.raises(IntegrityError), engine.begin() as connection:
            connection.execute(text("update dishes set spice_level = :level"), {"level": level})
    with pytest.raises(IntegrityError), engine.begin() as connection:
        connection.execute(
            text(
                "insert into dishes (restaurant_id, name, dish_type, vegetarian) "
                "values (:restaurant_id, 'Cơm', 'Cơm', false)"
            ),
            {"restaurant_id": restaurant_id},
        )
