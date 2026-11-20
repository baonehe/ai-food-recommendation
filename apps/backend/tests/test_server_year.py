from collections.abc import Iterator
from datetime import UTC, datetime

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

SERVER_YEAR_QUERY = "{ serverYear }"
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


def test_server_year_is_an_integer(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": SERVER_YEAR_QUERY})

    assert response.status_code == 200
    body = response.json()
    assert "errors" not in body
    assert type(body["data"]["serverYear"]) is int


def test_server_year_lies_between_two_readings_of_the_utc_year(client: TestClient) -> None:
    before = datetime.now(UTC).year
    response = client.post("/graphql", json={"query": SERVER_YEAR_QUERY})
    after = datetime.now(UTC).year

    assert before <= response.json()["data"]["serverYear"] <= after


@pytest.mark.usefixtures("unreachable_database")
def test_server_year_returns_when_the_database_refuses_connections(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": SERVER_YEAR_QUERY})

    body = response.json()
    assert "errors" not in body
    assert type(body["data"]["serverYear"]) is int


def test_server_year_with_a_sub_selection_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ serverYear { x } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
