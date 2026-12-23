import asyncio
import gc
import logging
import os
import socket
import time
from collections.abc import AsyncIterator, Callable, Iterator
from contextlib import asynccontextmanager
from dataclasses import dataclass, field
from typing import Any

import httpx2
import pytest
import uvloop
from fastapi.testclient import TestClient
from sqlalchemy.engine import make_url

from app.db import get_engine
from app.main import app
from app.repositories import database
from app.services import database_status

REACHABLE_QUERY = "{ databaseReachable }"
HEALTH_QUERY = "{ health }"
APP_META_QUERY = '{ appMeta(key: "no_such_key") }'
LOGGER_NAME = "app.services.database_status"
PASSWORD = "hunter2"


def warnings_logged(caplog: pytest.LogCaptureFixture) -> list[str]:
    return [
        record.getMessage()
        for record in caplog.records
        if record.name == LOGGER_NAME and record.levelno == logging.WARNING
    ]


@pytest.fixture(params=["stopped", "silent", "wrong_password", "missing_url"])
def failing_database(
    request: pytest.FixtureRequest, monkeypatch: pytest.MonkeyPatch
) -> Iterator[str]:
    listener = socket.create_server(("127.0.0.1", 0))
    silent_port = listener.getsockname()[1]
    urls = {
        "stopped": f"postgresql+psycopg://nobody:{PASSWORD}@127.0.0.1:1/missing",
        "silent": f"postgresql+psycopg://nobody:{PASSWORD}@127.0.0.1:{silent_port}/missing",
        "wrong_password": make_url(os.environ["DATABASE_URL"])
        .set(password=PASSWORD)
        .render_as_string(hide_password=False),
    }
    error_class = {"silent": "ConnectionTimeout", "missing_url": "KeyError"}.get(
        request.param, "OperationalError"
    )
    if request.param == "missing_url":
        monkeypatch.delenv("DATABASE_URL")
    else:
        monkeypatch.setenv("DATABASE_URL", urls[request.param])
    get_engine.cache_clear()
    yield error_class
    monkeypatch.undo()
    get_engine.cache_clear()
    listener.close()


@dataclass
class HangingPing:
    running: int = 0
    peak: int = 0

    async def __call__(self, opened: list[Any]) -> None:
        self.running += 1
        self.peak = max(self.peak, self.running)
        try:
            await asyncio.sleep(20)
        finally:
            self.running -= 1


@pytest.fixture
def hanging_ping(monkeypatch: pytest.MonkeyPatch) -> HangingPing:
    ping = HangingPing()
    monkeypatch.setattr(database, "ping", ping)
    return ping


@dataclass
class StallingProxy:
    host: str
    port: int
    stalling: bool = True
    writers: list[asyncio.StreamWriter] = field(default_factory=list)

    async def forward(
        self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter, watched: bool
    ) -> None:
        stalled = False
        while data := await reader.read(65536):
            stalled = stalled or (watched and self.stalling and b"select 1" in data.lower())
            if not stalled:
                writer.write(data)
        writer.close()

    async def handle(self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        upstream_reader, upstream_writer = await asyncio.open_connection(self.host, self.port)
        self.writers += [writer, upstream_writer]
        await asyncio.gather(
            self.forward(reader, upstream_writer, watched=True),
            self.forward(upstream_reader, writer, watched=False),
            return_exceptions=True,
        )


@asynccontextmanager
async def stalling_proxy(monkeypatch: pytest.MonkeyPatch) -> AsyncIterator[StallingProxy]:
    url = make_url(os.environ["DATABASE_URL"])
    assert url.host is not None
    proxy = StallingProxy(url.host, url.port or 5432)
    server = await asyncio.start_server(proxy.handle, "127.0.0.1", 0)
    through_proxy = url.set(
        host="127.0.0.1", port=server.sockets[0].getsockname()[1]
    ).update_query_dict({"sslmode": "disable"})
    monkeypatch.setenv("DATABASE_URL", through_proxy.render_as_string(hide_password=False))
    get_engine.cache_clear()
    try:
        yield proxy
    finally:
        server.close()
        for writer in proxy.writers:
            writer.close()
        monkeypatch.undo()
        get_engine.cache_clear()


async def post_all(queries: list[str]) -> tuple[list[Any], float]:
    transport = httpx2.ASGITransport(app=app)
    async with httpx2.AsyncClient(transport=transport, base_url="http://test") as client:
        started = time.monotonic()
        responses = await asyncio.gather(
            *(client.post("/graphql", json={"query": query}) for query in queries)
        )
        elapsed = time.monotonic() - started
        return [response.json() for response in responses], elapsed


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


def test_returns_true_without_a_token(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": REACHABLE_QUERY})

    assert response.json() == {"data": {"databaseReachable": True}}


def test_returns_true_with_a_wrong_token(client: TestClient) -> None:
    response = client.post(
        "/graphql",
        json={"query": REACHABLE_QUERY},
        headers={"Authorization": "Bearer not-a-real-token"},
    )

    assert response.json() == {"data": {"databaseReachable": True}}


def test_a_misspelled_field_returns_errors(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ databaseReachabel }"})

    assert response.json()["errors"]


def test_returns_true_for_twenty_concurrent_queries() -> None:
    bodies, _ = asyncio.run(post_all([REACHABLE_QUERY] * 20))

    assert bodies == [{"data": {"databaseReachable": True}}] * 20


def test_returns_false_and_logs_the_class_when_the_database_fails(
    client: TestClient, failing_database: str, caplog: pytest.LogCaptureFixture
) -> None:
    counted = database_status.failures.count
    started = time.monotonic()
    response = client.post("/graphql", json={"query": REACHABLE_QUERY})
    elapsed = time.monotonic() - started
    health = client.post("/graphql", json={"query": HEALTH_QUERY})

    assert response.json() == {"data": {"databaseReachable": False}}
    assert elapsed < 10
    assert health.json() == {"data": {"health": "ok"}}
    assert warnings_logged(caplog) == [f"database.unreachable error_class={failing_database}"]
    assert database_status.failures.count == counted + 1
    assert PASSWORD not in caplog.text
    assert "postgresql" not in caplog.text


def test_returns_false_within_ten_seconds_when_twenty_concurrent_checks_hang(
    hanging_ping: HangingPing, caplog: pytest.LogCaptureFixture
) -> None:
    async def scenario() -> tuple[list[Any], float, Any]:
        checks = asyncio.create_task(post_all([REACHABLE_QUERY] * 20))
        health, _ = await post_all([HEALTH_QUERY])
        bodies, elapsed = await checks
        return bodies, elapsed, health[0]

    bodies, elapsed, health = asyncio.run(scenario())

    assert bodies == [{"data": {"databaseReachable": False}}] * 20
    assert elapsed < 10
    assert health == {"data": {"health": "ok"}}
    assert hanging_ping.peak == 4
    assert hanging_ping.running == 0
    assert warnings_logged(caplog) == ["database.unreachable error_class=TimeoutError"] * 20


def test_app_meta_answers_while_checks_hang(hanging_ping: HangingPing) -> None:
    async def scenario() -> tuple[Any, bool]:
        checks = asyncio.create_task(post_all([REACHABLE_QUERY] * 40))
        await asyncio.sleep(0.5)
        app_meta, _ = await post_all([APP_META_QUERY])
        still_hanging = not checks.done()
        await checks
        return app_meta[0], still_hanging

    app_meta, still_hanging = asyncio.run(scenario())

    assert app_meta == {"data": {"appMeta": None}}
    assert still_hanging
    assert hanging_ping.peak == 4
    assert hanging_ping.running == 0


def test_many_aliases_in_one_request_hold_at_most_four_threads(
    hanging_ping: HangingPing,
) -> None:
    aliases = " ".join(f"a{index}: databaseReachable" for index in range(100))

    bodies, elapsed = asyncio.run(post_all([f"{{ {aliases} }}"]))

    assert bodies == [{"data": {f"a{index}": False for index in range(100)}}]
    assert elapsed < 10
    assert hanging_ping.peak == 4
    assert hanging_ping.running == 0


@pytest.mark.parametrize("loop_factory", [asyncio.new_event_loop, uvloop.new_event_loop])
def test_returns_false_then_true_again_after_a_proxy_stops_forwarding(
    monkeypatch: pytest.MonkeyPatch,
    loop_factory: Callable[[], asyncio.AbstractEventLoop],
) -> None:
    async def scenario() -> tuple[list[Any], float, list[Any], float]:
        async with stalling_proxy(monkeypatch) as proxy:
            stalled, stalled_for = await post_all([REACHABLE_QUERY] * 4)
            proxy.stalling = False
            recovered, recovered_in = await post_all([REACHABLE_QUERY] * 4)
            return stalled, stalled_for, recovered, recovered_in

    with asyncio.Runner(loop_factory=loop_factory) as runner:
        stalled, stalled_for, recovered, recovered_in = runner.run(scenario())

    assert stalled == [{"data": {"databaseReachable": False}}] * 4
    assert stalled_for < 10
    assert recovered == [{"data": {"databaseReachable": True}}] * 4
    assert recovered_in < 20


def test_connection_settings_keep_a_special_password_and_sslmode(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    url = make_url("postgresql+psycopg://app@db.example:6543/food?sslmode=require")
    monkeypatch.setenv(
        "DATABASE_URL", url.set(password="p w@d+%").render_as_string(hide_password=False)
    )
    get_engine.cache_clear()

    settings = database.connection_settings()

    monkeypatch.undo()
    get_engine.cache_clear()
    assert settings["password"] == "p w@d+%"
    assert settings["sslmode"] == "require"
    assert settings["connect_timeout"] == 3


@pytest.mark.parametrize("loop_factory", [asyncio.new_event_loop, uvloop.new_event_loop])
def test_a_timed_out_check_logs_one_line_and_no_database_address(
    monkeypatch: pytest.MonkeyPatch,
    caplog: pytest.LogCaptureFixture,
    loop_factory: Callable[[], asyncio.AbstractEventLoop],
) -> None:
    async def scenario() -> list[Any]:
        async with stalling_proxy(monkeypatch):
            bodies, _ = await post_all([REACHABLE_QUERY])
            await asyncio.sleep(1)
            return bodies

    with asyncio.Runner(loop_factory=loop_factory) as runner:
        bodies = runner.run(scenario())
    gc.collect()

    assert bodies == [{"data": {"databaseReachable": False}}]
    assert [
        (record.name, record.getMessage())
        for record in caplog.records
        if record.levelno >= logging.WARNING
    ] == [(LOGGER_NAME, "database.unreachable error_class=TimeoutError")]
    assert "127.0.0.1" not in caplog.text


@pytest.mark.parametrize("loop_factory", [asyncio.new_event_loop, uvloop.new_event_loop])
def test_a_check_still_ends_when_the_socket_cannot_be_duplicated(
    monkeypatch: pytest.MonkeyPatch,
    caplog: pytest.LogCaptureFixture,
    loop_factory: Callable[[], asyncio.AbstractEventLoop],
) -> None:
    def no_file_descriptor_left(descriptor: int) -> int:
        raise OSError(24, "Too many open files")

    async def scenario() -> tuple[list[Any], float, int]:
        async with stalling_proxy(monkeypatch):
            with monkeypatch.context() as patch:
                patch.setattr(os, "dup", no_file_descriptor_left)
                bodies, elapsed = await post_all([REACHABLE_QUERY])
            pending = [
                task
                for task in asyncio.all_tasks()
                if getattr(task.get_coro(), "__name__", "") == "ping"
            ]
            return bodies, elapsed, len(pending)

    with asyncio.Runner(loop_factory=loop_factory) as runner:
        bodies, elapsed, pending = runner.run(scenario())

    assert bodies == [{"data": {"databaseReachable": False}}]
    assert elapsed < 10
    assert pending == 0
    assert [
        record.getMessage() for record in caplog.records if record.levelno >= logging.WARNING
    ] == ["database.unreachable error_class=TimeoutError"]
