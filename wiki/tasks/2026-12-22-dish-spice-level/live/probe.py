import json
import os
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time
import urllib.request
from contextlib import contextmanager
from pathlib import Path
from uuid import uuid4

from openpyxl import Workbook
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

SERVER = make_url(os.environ["DATABASE_URL"])
LIMIT_SECONDS = 1.0
DISH_QUERY = "query Dish($id: ID!) { dish(id: $id) { id name spiceLevel } }"
WRONG_TOKEN = {"Authorization": "Bearer not-a-real-token"}
FIRST_LEVELS = {"Món không cay": 0, "Món ít cay": 1, "Món cay vừa": 2, "Món rất cay": 3}
SECOND_LEVELS = {"Món không cay": 3, "Món ít cay": 2, "Món cay vừa": 1}
LEFT_OUT = "Món rất cay"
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


def environment(url):
    values = {k: v for k, v in os.environ.items() if k != "GRAPHQL_INTROSPECTION"}
    return {
        **values,
        "DATABASE_URL": url.render_as_string(hide_password=False),
        "PYTHONDONTWRITEBYTECODE": "1",
    }


def run_module(url, *args):
    return subprocess.run(
        [sys.executable, "-m", *args],
        env=environment(url),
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
            left = connection.execute(
                text("select count(*) from pg_database where datname = :name"), {"name": name}
            ).scalar_one()
        admin.dispose()
        expect(f"scratch database {name} dropped", left == 0)


def free_port():
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        return listener.getsockname()[1]


def post(port, query, variables=None, headers=None):
    request = urllib.request.Request(
        f"http://127.0.0.1:{port}/graphql",
        json.dumps({"query": query, "variables": variables}).encode(),
        {"content-type": "application/json", **(headers or {})},
    )
    start = time.perf_counter()
    with urllib.request.urlopen(request, timeout=30) as response:
        raw = response.read().decode()
    return time.perf_counter() - start, raw


@contextmanager
def running_server(url):
    port = free_port()
    server = subprocess.Popen(
        [
            "/opt/venv/bin/uvicorn",
            "app.main:app",
            "--host",
            "127.0.0.1",
            "--port",
            str(port),
            "--log-level",
            "critical",
        ],
        env=environment(url),
        stderr=subprocess.DEVNULL,
    )
    try:
        for _ in range(100):
            if server.poll() is not None:
                raise RuntimeError("the server stopped while starting")
            try:
                post(port, "{ health }")
                break
            except OSError:
                time.sleep(0.2)
        else:
            raise RuntimeError("the server did not answer")
        show(f"server on 127.0.0.1:{port}, GRAPHQL_INTROSPECTION unset")
        yield port
    finally:
        server.kill()
        server.wait()


def read_rows(url, statement):
    engine = create_engine(url)
    try:
        with engine.connect() as connection:
            return [tuple(row) for row in connection.execute(text(statement))]
    finally:
        engine.dispose()


def snapshot(url):
    return {
        table: read_rows(url, f"select * from {table} order by 1, 2")
        for table in ("restaurants", "opening_shifts", "dishes")
    }


def run_import(url, folder, rows, columns=tuple(ROW)):
    workbook = Workbook()
    sheet = workbook.active
    sheet.append(list(columns))
    for changes in rows:
        values = {**ROW, **changes}
        sheet.append([values[column] for column in columns])
    path = Path(folder) / f"catalog-{uuid4().hex}.xlsx"
    workbook.save(path)
    show(f"import {path.name} --no-geocode")
    for number, changes in enumerate(rows, start=2):
        show(f"  row {number}: {changes}")
    completed = run_module(url, "app.importer", str(path), "--no-geocode")
    show(f"  exit {completed.returncode}")
    for line in (completed.stdout + completed.stderr).splitlines():
        show(f"  | {line}")
    return completed


def level_rows(levels):
    return [{"ten_mon": name, "do_cay": level} for name, level in levels.items()]


def ask_dish(port, dish_id, headers=None):
    _, raw = post(port, DISH_QUERY, {"id": dish_id}, headers)
    body = json.loads(raw)
    token = "wrong token" if headers else "no token"
    show(f"dish(id: {dish_id!r}), {token} -> {json.dumps(body, ensure_ascii=False)}")
    return body, raw


def codes_of(body):
    return [error["extensions"]["code"] for error in body.get("errors") or []]


def expect_levels(port, ids, levels):
    for name, level in levels.items():
        wanted = {"data": {"dish": {"id": ids[name], "name": name, "spiceLevel": level}}}
        for headers in (None, WRONG_TOKEN):
            body, _ = ask_dish(port, ids[name], headers)
            expect(f"{name} has level {level}", body == wanted)


def expect_refusal(port, dish_id, code):
    body, raw = ask_dish(port, dish_id)
    expect(code, codes_of(body) == [code] and body["data"] == {"dish": None})
    return raw


def dish_ids(url):
    return {name: str(key) for name, key in read_rows(url, "select name, id from dishes")}


def dish_success(url, folder):
    with running_server(url) as port:
        first = run_import(url, folder, level_rows(FIRST_LEVELS))
        expect("the first import exits 0", first.returncode == 0)
        ids = dish_ids(url)
        expect_levels(port, ids, FIRST_LEVELS)
        second = run_import(url, folder, level_rows(SECOND_LEVELS))
        expect("the second import exits 0", second.returncode == 0)
        expect("the ids stay the same", dish_ids(url) == ids)
        hidden = [name for (name,) in read_rows(url, "select name from dishes where hidden")]
        show(f"hidden dishes: {hidden}")
        expect(f"only {LEFT_OUT} is hidden", hidden == [LEFT_OUT])
        expect_levels(port, ids, {**SECOND_LEVELS, LEFT_OUT: FIRST_LEVELS[LEFT_OUT]})


def dish_failure(url, folder):
    with running_server(url) as port:
        completed = run_import(url, folder, level_rows(FIRST_LEVELS))
        expect("the import exits 0", completed.returncode == 0)
        for dish_id in ("abc", "0", "05", "-1", "9223372036854775808"):
            expect_refusal(port, dish_id, "BAD_REQUEST")
        unused = str(max(int(key) for key in dish_ids(url).values()) + 1000)
        expect_refusal(port, unused, "NOT_FOUND")
    closed = free_port()
    password = uuid4().hex
    unreachable = SERVER.set(host="127.0.0.1", port=closed, password=password)
    show("second server, its database address is a closed port")
    with running_server(unreachable) as port:
        raw = expect_refusal(port, "1", "DATABASE_UNAVAILABLE")
        secrets = ("127.0.0.1", str(closed), password, SERVER.host, SERVER.password)
        expect(
            "the reply holds no host, port or password",
            not any(secret and secret in raw for secret in secrets),
        )


def import_failure(url, folder):
    valid = run_import(url, folder, level_rows(FIRST_LEVELS))
    expect("the valid import exits 0", valid.returncode == 0)
    before = snapshot(url)
    show(f"rows before: { {table: len(rows) for table, rows in before.items()} }")
    expect("the database holds 4 dishes", len(before["dishes"]) == 4)

    reasons = {
        2: "is required",
        3: "must be a number",
        4: "must be a whole number",
        5: "must be between 0 and 3",
        6: "must be between 0 and 3",
    }
    values = (None, "cay", 1.5, -1, 4)
    rows = [{"ten_mon": f"Món {i}", "do_cay": value} for i, value in enumerate(values, start=1)]
    refused = run_import(url, folder, [*rows, {"ten_mon": "Món không cay", "do_cay": 3}])
    lines = [line for line in refused.stderr.splitlines() if line.startswith("row ")]
    expect("the import exits non-zero", refused.returncode != 0)
    expect(
        "one line per invalid row, with its number, column and reason",
        lines == [f"row {row}, do_cay: {reason}" for row, reason in reasons.items()],
    )
    expect("every row of the database is unchanged", snapshot(url) == before)

    columns = tuple(column for column in ROW if column != "do_cay")
    old_file = run_import(url, folder, [{"ten_mon": "Món mới"}], columns)
    expect("the import without the column exits non-zero", old_file.returncode != 0)
    expect("missing columns: do_cay is printed", "missing columns: do_cay" in old_file.stderr)
    expect("every row of the database is unchanged", snapshot(url) == before)


def request_limit_success(url, folder):
    with running_server(url) as port:
        completed = run_import(url, folder, level_rows({"Món cay vừa": 2}))
        expect("the import exits 0", completed.returncode == 0)
        dish_id = dish_ids(url)["Món cay vừa"]

        seconds, raw = post(port, f"{{ {'health ' * 100}}}")
        show(f"100 health fields -> {seconds:.3f} s, {raw}")
        expect("100 fields are answered", json.loads(raw) == {"data": {"health": "ok"}})

        fields = " ".join(f'a{i}: dish(id: "{dish_id}") {{ spiceLevel }}' for i in range(50))
        seconds, raw = post(port, f"{{ {fields} }}")
        body = json.loads(raw)
        answered = len((body.get("data") or {}).values())
        show(f"50 aliased dish -> {seconds:.3f} s, {answered} answers, codes {codes_of(body)}")
        expect(
            "50 aliased dish are answered",
            body == {"data": {f"a{i}": {"spiceLevel": 2} for i in range(50)}},
        )


def drive_oversized(port, label, query):
    replies = []
    sender = threading.Thread(target=lambda: replies.append(post(port, query)))
    sender.start()
    time.sleep(0.2)
    health_seconds, health = post(port, "{ health }")
    sender.join()
    if not replies:
        expect(f"{label} is answered", False)
        return
    seconds, raw = replies[0]
    body = json.loads(raw)
    show(f"{label}: {len(query)} bytes -> {seconds:.3f} s, {raw}")
    show(f"  health sent 0.2 s later -> {health_seconds:.3f} s, {health}")
    expect("refused with BAD_REQUEST", codes_of(body) == ["BAD_REQUEST"] and body["data"] is None)
    expect("refused within 1 s", seconds < LIMIT_SECONDS)
    expect("health answers", json.loads(health) == {"data": {"health": "ok"}})
    expect("health answers within 1 s", health_seconds < LIMIT_SECONDS)


def request_limit_failure(url, folder):
    left, right = "x: dbSchemaVersion " * 350, "x: __typename " * 350
    aliases = f"{{ a: appInfo {{ {left}}} a: appInfo {{ {right}}} }}"
    left, right = "dbSchemaVersion(a: 1) " * 350, "dbSchemaVersion(a: 2) " * 350
    arguments = f"{{ appInfo {{ {left}}} appInfo {{ {right}}} }}"
    with running_server(url) as port:
        drive_oversized(port, "702 conflicting aliases", aliases)
        drive_oversized(port, "702 fields with conflicting arguments, no alias", arguments)


MODES = {
    "dish-success": dish_success,
    "dish-failure": dish_failure,
    "import-failure": import_failure,
    "request-limit-success": request_limit_success,
    "request-limit-failure": request_limit_failure,
}


def main():
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    drive = MODES[sys.argv[1]]
    with scratch_database() as url, tempfile.TemporaryDirectory() as folder:
        drive(url, folder)
    passed = all(results)
    show(f"{'PASS' if passed else 'FAIL'}: {sum(results)} of {len(results)} expectations held")
    return 0 if passed else 1


sys.exit(main())
