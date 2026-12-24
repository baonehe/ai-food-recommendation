import os
import socket
import subprocess
import sys
import tempfile
from contextlib import contextmanager
from pathlib import Path
from uuid import uuid4

from openpyxl import Workbook
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

SERVER = make_url(os.environ["DATABASE_URL"])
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
        timeout=30,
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


def run_import(url, folder, **changes):
    workbook = Workbook()
    sheet = workbook.active
    sheet.append(list(ROW))
    sheet.append(list({**ROW, **changes}.values()))
    path = Path(folder) / "catalog.xlsx"
    workbook.save(path)
    show(f"import catalog.xlsx --no-geocode, changes {changes}")
    completed = run_module(url, "app.importer", str(path), "--no-geocode")
    show(f"  exit {completed.returncode}")
    for line in (completed.stdout + completed.stderr).splitlines():
        show(f"  | {line}")
    return completed


def success(folder):
    with scratch_database() as url:
        valid = run_import(url, folder)
        expect("a valid file exits 0", valid.returncode == 0)
        expect("a valid file prints its counts", "restaurants: 1 added" in valid.stdout)
        invalid = run_import(url, folder, do_cay=4)
        expect("an invalid row exits 1", invalid.returncode == 1)
        expect("an invalid row is named", "row 2, do_cay" in invalid.stderr)


def failure(folder):
    password = uuid4().hex
    port = closed_port()
    show("the database address is a closed port")
    completed = run_import(SERVER.set(host="127.0.0.1", port=port, password=password), folder)
    lines = completed.stderr.splitlines()
    expect("exits 3", completed.returncode == 3)
    expect("prints one line", len(lines) == 1)
    expect("says the database is unavailable", "database unavailable" in completed.stderr.lower())
    expect("prints no traceback", "Traceback" not in completed.stderr)
    expect("prints no password", password not in completed.stderr)


def main():
    with tempfile.TemporaryDirectory() as folder:
        {"success": success, "failure": failure}[sys.argv[1]](folder)
    passed = all(results)
    show(f"{'PASS' if passed else 'FAIL'}: {sum(results)} of {len(results)} expectations held")
    return 0 if passed else 1


sys.exit(main())
