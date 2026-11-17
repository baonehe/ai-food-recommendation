from collections.abc import Iterator
from datetime import UTC, datetime

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

SERVER_MONTH_QUERY = "{ serverMonth }"
UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"
EXPECTED_NAMES = (
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
)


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


def test_server_month_is_one_of_the_twelve_english_names(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": SERVER_MONTH_QUERY})

    assert response.status_code == 200
    body = response.json()
    assert "errors" not in body
    assert body["data"]["serverMonth"] in EXPECTED_NAMES


def test_server_month_is_the_name_of_a_utc_month_read_around_the_request(
    client: TestClient,
) -> None:
    before = EXPECTED_NAMES[datetime.now(UTC).month - 1]
    response = client.post("/graphql", json={"query": SERVER_MONTH_QUERY})
    after = EXPECTED_NAMES[datetime.now(UTC).month - 1]

    assert response.json()["data"]["serverMonth"] in {before, after}


@pytest.mark.usefixtures("unreachable_database")
def test_server_month_returns_when_the_database_refuses_connections(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": SERVER_MONTH_QUERY})

    body = response.json()
    assert "errors" not in body
    assert body["data"]["serverMonth"] in EXPECTED_NAMES


def test_server_month_with_a_sub_selection_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ serverMonth { x } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
