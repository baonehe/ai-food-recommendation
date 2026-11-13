from collections.abc import Iterator
from datetime import UTC, datetime

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

SERVER_WEEKDAY_QUERY = "{ serverWeekday }"
UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"
EXPECTED_NAMES = (
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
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


def test_server_weekday_is_one_of_the_seven_english_names(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": SERVER_WEEKDAY_QUERY})

    assert response.status_code == 200
    body = response.json()
    assert "errors" not in body
    assert body["data"]["serverWeekday"] in EXPECTED_NAMES


def test_server_weekday_is_the_name_of_a_utc_date_read_around_the_request(
    client: TestClient,
) -> None:
    before = EXPECTED_NAMES[datetime.now(UTC).weekday()]
    response = client.post("/graphql", json={"query": SERVER_WEEKDAY_QUERY})
    after = EXPECTED_NAMES[datetime.now(UTC).weekday()]

    assert response.json()["data"]["serverWeekday"] in {before, after}


@pytest.mark.usefixtures("unreachable_database")
def test_server_weekday_returns_when_the_database_refuses_connections(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": SERVER_WEEKDAY_QUERY})

    body = response.json()
    assert "errors" not in body
    assert body["data"]["serverWeekday"] in EXPECTED_NAMES


def test_server_weekday_with_a_sub_selection_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ serverWeekday { x } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
