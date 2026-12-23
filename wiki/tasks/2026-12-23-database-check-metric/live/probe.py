import json
import os
import re
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time
import urllib.request
from contextlib import contextmanager
from datetime import UTC, datetime, timedelta

PORT = 8099
RUNNING_PORT = 8000
DATABASE_PORT = 1
DATABASE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"
SECRETS = ("hunter2", "nobody", "postgresql")
FAILURES = "{ databaseCheckFailures { count since } }"
REACHABLE = "{ databaseReachable }"
BOTH = "{ databaseReachable databaseCheckFailures { count since } }"
ALIASES = "{ a: databaseReachable b: databaseReachable c: databaseReachable }"
LINE = re.compile(r"^database\.unreachable error_class=\w+$")
results = []
replies = []


def expect(label, held):
    results.append(bool(held))
    print(f"  {'ok' if held else 'NOT HELD'}: {label}", flush=True)


def send(port, query):
    request = urllib.request.Request(
        f"http://127.0.0.1:{port}/graphql",
        json.dumps({"query": query}).encode(),
        {"content-type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=10) as response:
        return response.read().decode()


def post(query, port=PORT):
    raw = send(port, query)
    replies.append(raw)
    print(f"{port} {query} -> {raw}", flush=True)
    return json.loads(raw)


def read_failures(port=PORT):
    body = post(FAILURES, port)
    expect("databaseCheckFailures has no errors", "errors" not in body)
    return body["data"]["databaseCheckFailures"]


def port_is_open():
    with socket.socket() as client:
        client.settimeout(2)
        return client.connect_ex(("127.0.0.1", PORT)) == 0


@contextmanager
def running_server(log):
    if port_is_open():
        raise RuntimeError("the port is already in use")
    environment = {**os.environ, "DATABASE_URL": DATABASE_URL, "PYTHONDONTWRITEBYTECODE": "1"}
    command = ["/opt/venv/bin/uvicorn", "app.main:app", "--host", "127.0.0.1"]
    launched = datetime.now(UTC)
    server = subprocess.Popen(
        [*command, "--port", str(PORT)],
        env=environment,
        stdout=subprocess.DEVNULL,
        stderr=log,
    )
    try:
        for _ in range(150):
            if server.poll() is not None:
                raise RuntimeError("the server stopped while starting")
            asked = datetime.now(UTC)
            try:
                raw = send(PORT, FAILURES)
                break
            except OSError:
                time.sleep(0.1)
        else:
            raise RuntimeError("the server did not answer")
        replies.append(raw)
        print(f"pid {server.pid} launched {launched.isoformat()}")
        print(f"first accepted request sent {asked.isoformat()} -> {raw}", flush=True)
        yield launched, asked, json.loads(raw)
    finally:
        server.terminate()
        try:
            server.wait(10)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait()
        print(f"pid {server.pid} stopped, port {PORT} open: {port_is_open()}", flush=True)


def judge_log(log, count):
    log.flush()
    log.seek(0)
    text = log.read()
    print("--- stderr of the temporary backend")
    print(text.rstrip())
    print("--- end of stderr")
    lines = [line for line in text.splitlines() if "database.unreachable" in line]
    expect(f"{len(lines)} database.unreachable lines equal the count {count}", len(lines) == count)
    expect("each line holds only the error class", all(LINE.match(line) for line in lines))
    for secret in SECRETS:
        expect(f"stderr holds no {secret}", secret not in text)
        expect(f"no reply holds {secret}", all(secret not in raw for raw in replies))
    expect("stderr holds no traceback", "Traceback" not in text)


def accept(listener, connections):
    while True:
        try:
            client, _ = listener.accept()
        except OSError:
            return
        connections.append(1)
        client.close()


def judge_connections():
    connections = []
    with socket.socket() as listener:
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        listener.bind(("127.0.0.1", DATABASE_PORT))
        listener.listen()
        threading.Thread(target=accept, args=(listener, connections), daemon=True).start()
        for _ in range(3):
            read_failures()
        time.sleep(0.5)
        expect(f"databaseCheckFailures opened {len(connections)} connections", not connections)
        reachable = post(REACHABLE)["data"]["databaseReachable"]
        expect(
            f"control: databaseReachable opened {len(connections)} connections",
            reachable is False and connections,
        )
        listener.shutdown(socket.SHUT_RDWR)


def counting():
    print("== running backend, database up")
    before = read_failures(RUNNING_PORT)
    expect("databaseReachable is true", post(REACHABLE, RUNNING_PORT)["data"]["databaseReachable"] is True)
    expect("a true check changes nothing", read_failures(RUNNING_PORT) == before)
    print("== temporary backend, database stopped")
    with tempfile.TemporaryFile("w+") as log:
        with running_server(log) as (launched, asked, body):
            expect("the first reply has no errors", "errors" not in body)
            first = body["data"]["databaseCheckFailures"]
            since = datetime.fromisoformat(first["since"])
            expect("a new process has count 0", first["count"] == 0)
            expect("since has the UTC offset", since.utcoffset() == timedelta(0) and first["since"].endswith("+00:00"))
            expect("since is between launch and first request", launched <= since <= asked)
            for _ in range(3):
                body = post(REACHABLE)
                expect("databaseReachable is false", body == {"data": {"databaseReachable": False}})
            expect("count is 3, since is the same", read_failures() == {**first, "count": 3})
            expect("reading leaves both unchanged", read_failures() == {**first, "count": 3})
            body = post(BOTH)
            expect("both fields return with no errors", "errors" not in body)
            expect("databaseReachable is false", body["data"]["databaseReachable"] is False)
            expect("the count is 3 or 4", body["data"]["databaseCheckFailures"]["count"] in (3, 4))
            expect("the next count is 4", read_failures() == {**first, "count": 4})
            body = post(ALIASES)
            expect("three aliases are false", body == {"data": {"a": False, "b": False, "c": False}})
            expect("three aliases add 3", read_failures() == {**first, "count": 7})
            print("== a listener stands in for the database, to see connections")
            judge_connections()
            last = read_failures()
            expect("the last count is 8, since is the same", last == {**first, "count": 8})
        judge_log(log, last["count"])


def restart():
    with tempfile.TemporaryFile("w+") as log:
        with running_server(log) as (_, _, body):
            first = body["data"]["databaseCheckFailures"]
            for _ in range(2):
                post(REACHABLE)
            before = read_failures()
            expect("count is 2 before the restart", before == {**first, "count": 2})
        expect("the first process is gone", not port_is_open())
        judge_log(log, before["count"])
    print("== restart")
    with tempfile.TemporaryFile("w+") as log:
        with running_server(log) as (launched, asked, body):
            after = body["data"]["databaseCheckFailures"]
            since = datetime.fromisoformat(after["since"])
            expect("count is 0 after the restart", after["count"] == 0)
            expect("since is later than before", since > datetime.fromisoformat(before["since"]))
            expect("since is between launch and first request", launched <= since <= asked)
        judge_log(log, 0)


signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
{"counting": counting, "restart": restart}[sys.argv[1]]()
expect("the temporary backend is gone", not port_is_open())
print(f"{'PASS' if all(results) else 'FAIL'}: {sum(results)} of {len(results)} expectations held")
sys.exit(0 if all(results) else 1)
