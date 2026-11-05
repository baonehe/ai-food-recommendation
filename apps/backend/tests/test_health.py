from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

HEALTH_QUERY = "{ health }"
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


def test_health_returns_ok(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": HEALTH_QUERY})

    assert response.status_code == 200
    assert response.json() == {"data": {"health": "ok"}}


@pytest.mark.usefixtures("unreachable_database")
def test_health_returns_ok_when_the_database_refuses_connections(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": HEALTH_QUERY})

    assert response.json() == {"data": {"health": "ok"}}


def test_health_with_a_sub_selection_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ health { x } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
