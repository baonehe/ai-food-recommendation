from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

APP_NAME_QUERY = "{ appName }"
APP_NAME = "AI Food Recommendation"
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


def test_app_name_returns_the_app_name(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": APP_NAME_QUERY})

    assert response.status_code == 200
    assert response.json() == {"data": {"appName": APP_NAME}}


@pytest.mark.usefixtures("unreachable_database")
def test_app_name_returns_when_the_database_refuses_connections(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": APP_NAME_QUERY})

    assert response.status_code == 200
    assert response.json() == {"data": {"appName": APP_NAME}}
