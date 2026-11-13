from collections.abc import Iterator
from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

SERVER_TIME_QUERY = "{ serverTime }"
UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


@pytest.fixture
def unreachable_database(monkeypatch: pytest.MonkeyPatch) -> Iterator[None]:
    monkeypatch.setenv("DATABASE_URL", UNREACHABLE_URL)
    get_engine.cache_clear()
    yield
    monkeypatch.undo()
    get_engine.cache_clear()


def test_server_time_returns_an_iso_8601_string(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": SERVER_TIME_QUERY})

    assert response.status_code == 200
    body = response.json()
    assert "errors" not in body
    assert isinstance(body["data"]["serverTime"], str)
    datetime.fromisoformat(body["data"]["serverTime"])


def test_server_time_is_utc_and_read_during_the_request(client: TestClient) -> None:
    before = datetime.now(UTC)
    response = client.post("/graphql", json={"query": SERVER_TIME_QUERY})
    after = datetime.now(UTC)

    parsed = datetime.fromisoformat(response.json()["data"]["serverTime"])
    assert parsed.utcoffset() == timedelta(0)
    assert before <= parsed <= after


@pytest.mark.usefixtures("unreachable_database")
def test_server_time_is_returned_when_the_database_refuses_connections(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": SERVER_TIME_QUERY})

    body = response.json()
    assert "errors" not in body
    datetime.fromisoformat(body["data"]["serverTime"])


def test_server_time_with_a_sub_selection_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ serverTime { x } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
