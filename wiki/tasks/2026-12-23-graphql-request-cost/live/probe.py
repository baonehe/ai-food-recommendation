import json
import os
import signal
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager

from graphql import get_introspection_query

LIMIT_SECONDS = 1.0
APP_QUERIES = {
    "AppInfo": "query AppInfo {\n  appInfo {\n    dbSchemaVersion\n  }\n}\n",
    "DatabaseStatus": "query DatabaseStatus {\n  databaseReachable\n}\n",
    "Dish": "query Dish($id: ID!) { dish(id: $id) { id name spiceLevel } }",
}
results = []


def expect(label, held):
    results.append(bool(held))
    print(f"  {'ok' if held else 'NOT HELD'}: {label}", flush=True)


def free_port():
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        return listener.getsockname()[1]


def post(port, query, variables=None):
    request = urllib.request.Request(
        f"http://127.0.0.1:{port}/graphql",
        json.dumps({"query": query, "variables": variables}).encode(),
        {"content-type": "application/json"},
    )
    start = time.perf_counter()
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            raw = response.read().decode()
    except urllib.error.HTTPError as error:
        code = "TOO_LARGE" if error.code == 413 else f"HTTP_{error.code}"
        raw = json.dumps({"data": None, "errors": [{"extensions": {"code": code}}]})
    return time.perf_counter() - start, raw


@contextmanager
def running_server(introspection):
    port = free_port()
    values = {k: v for k, v in os.environ.items() if k != "GRAPHQL_INTROSPECTION"}
    if introspection:
        values["GRAPHQL_INTROSPECTION"] = "on"
    command = ["/opt/venv/bin/uvicorn", "app.main:app", "--host", "127.0.0.1"]
    server = subprocess.Popen(
        [*command, "--port", str(port), "--log-level", "critical"],
        env={**values, "PYTHONDONTWRITEBYTECODE": "1"},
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
        print(f"server on 127.0.0.1:{port}, introspection {'on' if introspection else 'off'}")
        yield port
    finally:
        server.kill()
        server.wait()


def nested(levels, inner):
    return "{ " + "... { " * levels + inner + " }" * levels + " }"


def conflict(repeats, gap=""):
    left, right = "x: dbSchemaVersion " * repeats, "x: __typename " * repeats
    return f"a: appInfo {{ {left}}} {gap}a: appInfo {{ {right}}}"


def many_arguments():
    arguments = " ".join(f"a{index}:1" for index in range(100))
    return "{ " + f"health({arguments}) " * 100 + "}"


BLOCKING = {
    "98 conflicting fields in 99 inline fragments": nested(99, conflict(49)),
    "334 unknown spreads in 99 inline fragments": nested(
        99, " ".join(f"...f{i}" for i in range(334))
    ),
    "100 fields of 100 arguments": many_arguments(),
    "50 fields of 100 list items in 40 inline fragments": nested(
        40, f"health(a: [{'1 ' * 100}]) " * 50
    ),
    "98 conflicting fields after 62,400 line breaks": "\n" * 62_400 + f"{{ {conflict(49)} }}",
}


def codes_of(body):
    return {error["extensions"]["code"] for error in body.get("errors") or []}


def drive(label, query):
    replies = []
    with running_server(introspection=False) as port:
        sender = threading.Thread(target=lambda: replies.append(post(port, query)))
        sender.start()
        time.sleep(0.2)
        health_seconds, health = post(port, "{ health }")
        sender.join()
    return label, query, replies, health_seconds, health


def judge(label, query, replies, health_seconds, health):
    if not replies:
        expect(f"{label} is answered", False)
        return
    seconds, raw = replies[0]
    body = json.loads(raw)
    message = (body.get("errors") or [{}])[0].get("message", "")[:120]
    print(f"{label}: {len(query.encode())} bytes -> {seconds:.3f} s, reply {len(raw)} bytes")
    print(f"  first error: {message}")
    print(f"  health sent 0.2 s later -> {health_seconds:.3f} s")
    refused = codes_of(body) in ({"BAD_REQUEST"}, {"TOO_LARGE"}) and not body["data"]
    expect("refused with BAD_REQUEST or HTTP 413", refused)
    expect("refused within 1 s", seconds < LIMIT_SECONDS)
    expect("health is ok within 1 s", '"ok"' in health and health_seconds < LIMIT_SECONDS)


def failure():
    with ThreadPoolExecutor(len(BLOCKING)) as pool:
        for driven in list(pool.map(drive, BLOCKING, BLOCKING.values())):
            judge(*driven)


def success():
    with running_server(introspection=False) as port:
        for name, query in APP_QUERIES.items():
            seconds, raw = post(port, query, {"id": "1"} if name == "Dish" else None)
            print(f"{name} -> {seconds:.3f} s, {raw}")
            expect(f"{name} is not refused", "BAD_REQUEST" not in raw and seconds < LIMIT_SECONDS)
    with running_server(introspection=True) as port:
        query = get_introspection_query()
        seconds, raw = post(port, query)
        print(f"standard introspection: {len(query)} bytes -> {seconds:.3f} s, {len(raw)} bytes")
        expect("the schema is returned", "errors" not in json.loads(raw))
        expect("the schema is returned within 1 s", seconds < LIMIT_SECONDS)


signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
{"failure": failure, "success": success}[sys.argv[1]]()
print(f"{'PASS' if all(results) else 'FAIL'}: {sum(results)} of {len(results)} expectations held")
sys.exit(0 if all(results) else 1)
