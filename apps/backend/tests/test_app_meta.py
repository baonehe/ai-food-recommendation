from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text

from app.db import get_database_url, get_engine
from app.main import app

APP_META_QUERY = "query AppMeta($key: String!) { appMeta(key: $key) }"
INVALID_KEYS = [
    "",
    "a" * 65,
    "Schema_version",
    "schema-version",
    "schema version",
    "schema_version\n",
    "١",
]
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


def post_key(client: TestClient, key: str) -> dict:
    response = client.post("/graphql", json={"query": APP_META_QUERY, "variables": {"key": key}})
    return response.json()


def strings_in(value: object) -> Iterator[str]:
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for name, item in value.items():
            yield name
            yield from strings_in(item)
    elif isinstance(value, list):
        for item in value:
            yield from strings_in(item)


def test_app_meta_returns_the_value_of_the_schema_version_row(client: TestClient) -> None:
    with get_engine().connect() as connection:
        expected = connection.execute(
            text("select value from app_meta where key = 'schema_version'")
        ).scalar_one()

    response = client.post("/graphql", json={"query": '{ appMeta(key: "schema_version") }'})

    assert response.status_code == 200
    assert response.json() == {"data": {"appMeta": expected}}


def test_app_meta_returns_null_for_a_missing_key(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": '{ appMeta(key: "no_such_key") }'})

    assert response.json() == {"data": {"appMeta": None}}


def test_app_meta_accepts_a_64_character_key(client: TestClient) -> None:
    key = "a_0" * 21 + "z"

    assert len(key) == 64
    assert post_key(client, key) == {"data": {"appMeta": None}}


@pytest.mark.parametrize("key", INVALID_KEYS)
def test_app_meta_rejects_an_invalid_key(client: TestClient, key: str) -> None:
    body = post_key(client, key)

    assert body["data"] == {"appMeta": None}
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
    assert [error["message"] for error in body["errors"]] == ["Invalid key"]
    if key:
        assert not any(key in string for string in strings_in(body))


@pytest.mark.usefixtures("unreachable_database")
@pytest.mark.parametrize("key", INVALID_KEYS)
def test_app_meta_rejects_an_invalid_key_before_reading_the_database(
    client: TestClient, key: str
) -> None:
    body = post_key(client, key)

    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]


@pytest.mark.usefixtures("unreachable_database")
def test_app_meta_reports_database_unavailable_without_exception_text(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": '{ appMeta(key: "schema_version") }'})

    body = response.json()
    assert [error["extensions"]["code"] for error in body["errors"]] == ["DATABASE_UNAVAILABLE"]
    assert "hunter2" not in response.text
    assert "127.0.0.1" not in response.text


def test_app_meta_reports_database_unavailable_when_a_lock_blocks_the_query(
    client: TestClient,
) -> None:
    admin = create_engine(get_database_url())
    with admin.begin() as connection:
        connection.execute(text("lock table app_meta in access exclusive mode"))

        response = client.post("/graphql", json={"query": '{ appMeta(key: "schema_version") }'})
    admin.dispose()

    body = response.json()
    assert [error["extensions"]["code"] for error in body["errors"]] == ["DATABASE_UNAVAILABLE"]
