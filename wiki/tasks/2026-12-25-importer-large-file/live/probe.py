import os
import socket
import subprocess
import sys
import tempfile
import time
from contextlib import contextmanager
from pathlib import Path
from uuid import uuid4

from openpyxl import Workbook
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

SERVER = make_url(os.environ["DATABASE_URL"])
DISHES_PER_RESTAURANT = 100
ROW = {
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
results = []


def show(message):
    if SERVER.password:
        message = message.replace(SERVER.password, "[hidden]")
    print(message, flush=True)


def expect(label, held):
    results.append(bool(held))
    show(f"  {'ok' if held else 'NOT HELD'}: {label}")


def run_module(url, *args):
    return subprocess.run(
        [sys.executable, "-m", *args],
        env={
            **os.environ,
            "DATABASE_URL": url.render_as_string(hide_password=False),
            "PYTHONDONTWRITEBYTECODE": "1",
        },
        capture_output=True,
        text=True,
        timeout=500,
    )


@contextmanager
def scratch_database():
    name = f"test_{uuid4().hex}"
    admin = create_engine(SERVER, isolation_level="AUTOCOMMIT")
    try:
        with admin.connect() as connection:
            connection.execute(text(f'create database "{name}"'))
        show(f"scratch database {name} created")
        url = SERVER.set(database=name)
        migration = run_module(url, "alembic", "upgrade", "head")
        if migration.returncode != 0:
            show(migration.stderr)
            raise RuntimeError("the migration failed")
        yield url
    finally:
        with admin.connect() as connection:
            connection.execute(text(f'drop database if exists "{name}" with (force)'))
        admin.dispose()
        show(f"scratch database {name} dropped")


def closed_port():
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        return listener.getsockname()[1]


def run_import(url, folder, dish_count):
    workbook = Workbook(write_only=True)
    sheet = workbook.create_sheet()
    sheet.append(list(ROW))
    for index in range(dish_count):
        code = f"quan-thu-nghiem-{index // DISHES_PER_RESTAURANT:04}"
        sheet.append(list({**ROW, "ma_quan": code, "ten_mon": f"Món {index}"}.values()))
    path = Path(folder) / "catalog.xlsx"
    workbook.save(path)
    show(f"import a file of {dish_count} dishes with --no-geocode")
    started = time.monotonic()
    completed = run_module(url, "app.importer", str(path), "--no-geocode")
    show(f"  exit {completed.returncode} after {time.monotonic() - started:.1f} s")
    for line in (completed.stdout + completed.stderr).splitlines()[-12:]:
        show(f"  | {line[:300]}")
    return completed


def dish_counts(url):
    engine = create_engine(url)
    with engine.connect() as connection:
        row = connection.execute(
            text("select count(*) filter (where not hidden), count(*) filter (where hidden) from dishes")
        ).one()
    engine.dispose()
    show(f"  database answers: {row[0]} visible dishes, {row[1]} hidden dishes")
    return tuple(row)


def success(folder, dish_count):
    with scratch_database() as url:
        completed = run_import(url, folder, dish_count)
        stored = dish_counts(url)
        expect("the import exits 0", completed.returncode == 0)
        expect("does not say the database is unavailable", "unavailable" not in completed.stderr)
        expect("every dish of the file is stored", stored == (dish_count, 0))


def failure(folder, dish_count):
    show("the database address is a closed port")
    completed = run_import(SERVER.set(host="127.0.0.1", port=closed_port()), folder, dish_count)
    expect("exits 3", completed.returncode == 3)
    expect("prints one line", len(completed.stderr.splitlines()) == 1)
    expect("says the database is unavailable", "database unavailable" in completed.stderr)


def main():
    with tempfile.TemporaryDirectory() as folder:
        {"success": success, "failure": failure}[sys.argv[1]](folder, int(sys.argv[2]))
    passed = all(results)
    show(f"{'PASS' if passed else 'FAIL'}: {sum(results)} of {len(results)} expectations held")
    return 0 if passed else 1


sys.exit(main())
