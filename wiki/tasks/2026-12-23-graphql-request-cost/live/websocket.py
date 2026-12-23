import json
import os
import signal
import socket
import subprocess
import sys
import time
import urllib.error
import urllib.request
from contextlib import contextmanager

from websockets.exceptions import ConnectionClosed
from websockets.sync.client import connect

LIMIT_SECONDS = 1.0
MAX_BYTES = 65_536
TOO_BIG = 1009
results = []


def expect(label, held):
    results.append(bool(held))
    print(f"  {'ok' if held else 'NOT HELD'}: {label}", flush=True)


def free_port():
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        return listener.getsockname()[1]


def post(port, body):
    request = urllib.request.Request(
        f"http://127.0.0.1:{port}/graphql", body, {"content-type": "application/json"}
    )
    start = time.perf_counter()
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            status, raw = response.status, response.read().decode()
    except urllib.error.HTTPError as error:
        status, raw = error.code, error.read().decode()
    return time.perf_counter() - start, status, raw


@contextmanager
def running_server():
    port = free_port()
    values = {k: v for k, v in os.environ.items() if k != "GRAPHQL_INTROSPECTION"}
    command = ["/opt/venv/bin/uvicorn", "app.main:app", "--host", "127.0.0.1"]
    command += ["--port", str(port), "--ws-max-size", str(MAX_BYTES), "--log-level", "critical"]
    server = subprocess.Popen(
        command, env={**values, "PYTHONDONTWRITEBYTECODE": "1"}, stderr=subprocess.DEVNULL
    )
    try:
        for _ in range(100):
            if server.poll() is not None:
                raise RuntimeError("the server stopped while starting")
            try:
                post(port, b'{"query": "{ health }"}')
                break
            except OSError:
                time.sleep(0.2)
        else:
            raise RuntimeError("the server did not answer")
        print(" ".join(command))
        yield port
    finally:
        server.kill()
        server.wait()


def padded(before, after, size):
    text = before + " " * (size - len(before) - len(after)) + after
    assert len(text.encode()) == size
    return text


def subscribe(size):
    before = '{"id": "1", "type": "subscribe", "payload": {"query": "{ health'
    return padded(before, '}"}}', size)


@contextmanager
def opened(port, compression):
    with connect(
        f"ws://127.0.0.1:{port}/graphql",
        subprotocols=["graphql-transport-ws"],
        compression=compression,
        proxy=None,
    ) as connection:
        connection.send('{"type": "connection_init"}')
        assert json.loads(connection.recv(timeout=10))["type"] == "connection_ack"
        yield connection


def ask(connection, size):
    start = time.perf_counter()
    connection.send(subscribe(size))
    reply = json.loads(connection.recv(timeout=10))
    finished = json.loads(connection.recv(timeout=10))
    return time.perf_counter() - start, reply, finished


def success():
    with running_server() as port:
        for compression in (None, "deflate"):
            with opened(port, compression) as connection:
                seconds, reply, finished = ask(connection, MAX_BYTES)
                print(f"WebSocket message of {MAX_BYTES} bytes, compression {compression}")
                print(f"  {seconds:.3f} s, {json.dumps(reply)}, then {finished['type']}")
                answered = reply["type"] == "next"
                expect("health is ok", answered and reply["payload"]["data"] == {"health": "ok"})
                expect("answered within 1 s", seconds < LIMIT_SECONDS)


def health_still_answers(port):
    seconds, status, raw = post(port, b'{"query": "{ health }"}')
    print(f"  health afterwards -> {seconds:.3f} s, HTTP {status}, {raw}")
    answered = status == 200 and json.loads(raw)["data"] == {"health": "ok"}
    expect("health is ok within 1 s", answered and seconds < LIMIT_SECONDS)


def failure():
    with running_server() as port:
        for compression in (None, "deflate"):
            with opened(port, compression) as connection:
                print(f"WebSocket message of {MAX_BYTES + 1} bytes, compression {compression}")
                closed = None
                start = time.perf_counter()
                try:
                    ask(connection, MAX_BYTES + 1)
                except ConnectionClosed as error:
                    closed = error.rcvd
                seconds = time.perf_counter() - start
                print(f"  {seconds:.3f} s, close frame: {closed}")
                expect("the connection is closed with 1009", closed and closed.code == TOO_BIG)
                expect("closed within 1 s", seconds < LIMIT_SECONDS)
            health_still_answers(port)
        body = padded('{"query": "{ health', '}"}', MAX_BYTES + 1).encode()
        seconds, status, raw = post(port, body)
        print(f"POST body of {len(body)} bytes -> {seconds:.3f} s, HTTP {status}, {raw}")
        expect("refused with HTTP 413", status == 413)
        expect("refused within 1 s", seconds < LIMIT_SECONDS)
        health_still_answers(port)


signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
{"failure": failure, "success": success}[sys.argv[1]]()
print(f"{'PASS' if all(results) else 'FAIL'}: {sum(results)} of {len(results)} expectations held")
sys.exit(0 if all(results) else 1)
