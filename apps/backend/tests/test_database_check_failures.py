import asyncio
import os
import socket
import subprocess
import sys
import time
from collections.abc import Iterator
from contextlib import contextmanager
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

import httpx2
import pytest
from conftest import BACKEND_DIR, use_database
from fastapi.testclient import TestClient
from test_database_reachable import (
    PASSWORD,
    REACHABLE_QUERY,
    HangingPing,
    post_all,
    warnings_logged,
)

from app.main import app
from app.repositories import database
from app.services import database_status

FAILURES_QUERY = "{ databaseCheckFailures { count since } }"
USER = "nobody"
STOPPED_DATABASE = f"postgresql+psycopg://{USER}:{PASSWORD}@127.0.0.1:1/missing"
START_SECONDS = 30


@dataclass
class Backend:
    url: str
    launched_at: datetime
    ready_at: datetime

    def ask(self, query: str) -> Any:
        response = httpx2.post(f"{self.url}/graphql", json={"query": query}, timeout=15)
        return response.json()


def free_port() -> int:
    with socket.create_server(("127.0.0.1", 0)) as listener:
        port: int = listener.getsockname()[1]
        return port


def wait_until_listening(process: subprocess.Popen[bytes], port: int, log: Path) -> None:
    deadline = time.monotonic() + START_SECONDS
    while time.monotonic() < deadline:
        assert process.poll() is None, log.read_text()
        try:
            socket.create_connection(("127.0.0.1", port), 1).close()
            return
        except OSError:
            time.sleep(0.05)
    raise AssertionError(f"no listener after {START_SECONDS} seconds: {log.read_text()}")


@contextmanager
def running_backend(log: Path) -> Iterator[Backend]:
    port = free_port()
    launched_at = datetime.now(UTC)
    with log.open("wb") as stderr:
        process = subprocess.Popen(
            [sys.executable, "-m", "uvicorn", "app.main:app", "--port", str(port)],
            cwd=BACKEND_DIR,
            env={**os.environ, "DATABASE_URL": STOPPED_DATABASE},
            stdout=subprocess.DEVNULL,
            stderr=stderr,
        )
    try:
        wait_until_listening(process, port, log)
        yield Backend(f"http://127.0.0.1:{port}", launched_at, datetime.now(UTC))
    finally:
        process.terminate()
        try:
            process.wait(timeout=10)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


def ask(client: TestClient, query: str, headers: dict[str, str] | None = None) -> Any:
    return client.post("/graphql", json={"query": query}, headers=headers).json()


def read_failures(client: TestClient) -> Any:
    body = ask(client, FAILURES_QUERY)
    assert "errors" not in body
    return body["data"]["databaseCheckFailures"]


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


def test_a_new_process_has_counted_nothing_since_it_started(tmp_path: Path) -> None:
    with running_backend(tmp_path / "stderr.log") as backend:
        body = backend.ask(FAILURES_QUERY)

    assert "errors" not in body
    failures = body["data"]["databaseCheckFailures"]
    since = datetime.fromisoformat(failures["since"])
    assert failures["count"] == 0
    assert since.utcoffset() == timedelta(0)
    assert backend.launched_at <= since <= backend.ready_at


def test_a_restart_starts_again_from_zero(tmp_path: Path) -> None:
    first_log = tmp_path / "first.log"
    with running_backend(first_log) as backend:
        replies = [backend.ask(REACHABLE_QUERY) for _ in range(2)]
        before = backend.ask(FAILURES_QUERY)["data"]["databaseCheckFailures"]
    with running_backend(tmp_path / "second.log") as backend:
        after = backend.ask(FAILURES_QUERY)["data"]["databaseCheckFailures"]

    stderr = first_log.read_text()
    assert replies == [{"data": {"databaseReachable": False}}] * 2
    assert before["count"] == 2
    assert after["count"] == 0
    assert datetime.fromisoformat(after["since"]) > datetime.fromisoformat(before["since"])
    assert [line for line in stderr.splitlines() if "database.unreachable" in line] == [
        "database.unreachable error_class=OperationalError",
        "database.unreachable error_class=OperationalError",
    ]
    assert PASSWORD not in stderr
    assert USER not in stderr
    assert "postgresql" not in stderr


def test_each_failed_check_adds_one_and_a_successful_one_adds_nothing(client: TestClient) -> None:
    before = read_failures(client)
    with use_database(STOPPED_DATABASE):
        failed = [ask(client, REACHABLE_QUERY) for _ in range(3)]
    after_failures = read_failures(client)
    succeeded = ask(client, REACHABLE_QUERY)
    after_success = read_failures(client)

    assert failed == [{"data": {"databaseReachable": False}}] * 3
    assert after_failures == {"count": before["count"] + 3, "since": before["since"]}
    assert succeeded == {"data": {"databaseReachable": True}}
    assert after_success == after_failures


def test_twenty_failures_at_once_add_twenty(client: TestClient) -> None:
    before = read_failures(client)
    with use_database(STOPPED_DATABASE):
        bodies, _ = asyncio.run(post_all([REACHABLE_QUERY] * 20))

    assert bodies == [{"data": {"databaseReachable": False}}] * 20
    assert read_failures(client)["count"] == before["count"] + 20


def test_one_request_can_hold_both_fields(client: TestClient) -> None:
    before = read_failures(client)
    with use_database(STOPPED_DATABASE):
        body = ask(client, "{ databaseReachable databaseCheckFailures { count since } }")

    assert "errors" not in body
    assert body["data"]["databaseReachable"] is False
    assert body["data"]["databaseCheckFailures"]["since"] == before["since"]
    assert read_failures(client)["count"] == before["count"] + 1


def test_three_aliases_add_three(client: TestClient) -> None:
    before = read_failures(client)
    with use_database(STOPPED_DATABASE):
        body = ask(client, "{ a: databaseReachable b: databaseReachable c: databaseReachable }")

    assert body == {"data": {"a": False, "b": False, "c": False}}
    assert read_failures(client)["count"] == before["count"] + 3


def test_a_check_that_waits_out_its_time_adds_one(
    client: TestClient, monkeypatch: pytest.MonkeyPatch, caplog: pytest.LogCaptureFixture
) -> None:
    ping = HangingPing()
    monkeypatch.setattr(database, "ping", ping)

    async def scenario() -> tuple[list[Any], float]:
        full = asyncio.Semaphore(0)
        database_status.slots[asyncio.get_running_loop()] = full
        return await post_all([REACHABLE_QUERY])

    before = read_failures(client)
    bodies, elapsed = asyncio.run(scenario())

    assert bodies == [{"data": {"databaseReachable": False}}]
    assert 7.9 < elapsed < 10
    assert ping.peak == 0
    assert warnings_logged(caplog) == ["database.unreachable error_class=TimeoutError"]
    assert read_failures(client)["count"] == before["count"] + 1


def test_a_cancelled_check_adds_nothing(
    client: TestClient, monkeypatch: pytest.MonkeyPatch, caplog: pytest.LogCaptureFixture
) -> None:
    ping = HangingPing()
    monkeypatch.setattr(database, "ping", ping)

    async def scenario() -> tuple[int, list[bool | BaseException]]:
        checks = [asyncio.create_task(database_status.is_reachable()) for _ in range(5)]
        await asyncio.sleep(0.5)
        in_the_ping = ping.running
        for check in checks:
            check.cancel()
        return in_the_ping, await asyncio.gather(*checks, return_exceptions=True)

    before = read_failures(client)
    in_the_ping, results = asyncio.run(scenario())

    assert in_the_ping == 4
    assert [type(result) for result in results] == [asyncio.CancelledError] * 5
    assert warnings_logged(caplog) == []
    assert read_failures(client) == before


def test_reading_the_count_opens_no_database_connection(client: TestClient) -> None:
    with socket.create_server(("127.0.0.1", 0)) as listener:
        listener.setblocking(False)
        port = listener.getsockname()[1]
        with use_database(f"postgresql+psycopg://{USER}:{PASSWORD}@127.0.0.1:{port}/missing"):
            first = read_failures(client)
            second = read_failures(client)
            with pytest.raises(BlockingIOError):
                listener.accept()

            reachable = ask(client, REACHABLE_QUERY)
            connection, _ = listener.accept()
            connection.close()

    assert second == first
    assert reachable == {"data": {"databaseReachable": False}}


def test_a_wrong_token_gives_the_same_reply(client: TestClient) -> None:
    without_token = ask(client, FAILURES_QUERY)
    with_wrong_token = ask(client, FAILURES_QUERY, {"Authorization": "Bearer not-a-real-token"})

    assert "errors" not in with_wrong_token
    assert with_wrong_token == without_token


def test_a_misspelled_field_is_a_bad_request_that_names_the_type(client: TestClient) -> None:
    body = ask(client, "{ databaseCheckFailures { cuont } }")

    [error] = body["errors"]
    assert error["extensions"]["code"] == "BAD_REQUEST"
    assert "'DatabaseCheckFailures'" in error["message"]
