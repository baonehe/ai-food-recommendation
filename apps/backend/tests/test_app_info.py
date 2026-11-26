import os
from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import Column, MetaData, Table, Text, create_engine, text

from app.db import get_database_url, get_engine
from app.main import app
from app.repositories import app_meta as app_meta_repository
from app.services import app_info

APP_INFO_QUERY = "{ appInfo { dbSchemaVersion } }"
APP_NAME_QUERY = "{ appInfo { appName } }"
APP_NAME_AND_VERSION_QUERY = "{ appInfo { appName dbSchemaVersion } }"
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


def test_app_info_returns_the_schema_version_stored_in_app_meta(client: TestClient) -> None:
    with get_engine().connect() as connection:
        expected = connection.execute(
            text("select value from app_meta where key = 'schema_version'")
        ).scalar_one()

    response = client.post("/graphql", json={"query": APP_INFO_QUERY})

    assert response.status_code == 200
    assert response.json() == {"data": {"appInfo": {"dbSchemaVersion": expected}}}


def test_app_info_returns_the_app_name(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": APP_NAME_QUERY})

    assert response.status_code == 200
    assert response.json() == {"data": {"appInfo": {"appName": "AI Food Recommendation"}}}


def test_app_info_returns_the_app_name_with_the_schema_version(client: TestClient) -> None:
    with get_engine().connect() as connection:
        expected = connection.execute(
            text("select value from app_meta where key = 'schema_version'")
        ).scalar_one()

    response = client.post("/graphql", json={"query": APP_NAME_AND_VERSION_QUERY})

    assert response.status_code == 200
    assert response.json() == {
        "data": {"appInfo": {"appName": "AI Food Recommendation", "dbSchemaVersion": expected}}
    }


def test_app_info_reports_bad_request_for_the_old_schema_version_field(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": "{ appInfo { schemaVersion } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]


@pytest.mark.usefixtures("unreachable_database")
def test_app_info_reports_database_unavailable_without_exception_text(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": APP_INFO_QUERY})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["DATABASE_UNAVAILABLE"]
    assert "hunter2" not in response.text
    assert "127.0.0.1" not in response.text


@pytest.mark.usefixtures("unreachable_database")
def test_app_name_query_reports_database_unavailable_when_the_database_is_down(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": APP_NAME_QUERY})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["DATABASE_UNAVAILABLE"]
    assert "hunter2" not in response.text
    assert "127.0.0.1" not in response.text


def test_app_info_reports_internal_error_when_the_schema_version_row_is_missing(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(app_info, "SCHEMA_VERSION_KEY", "no_such_key")

    response = client.post("/graphql", json={"query": APP_INFO_QUERY})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["INTERNAL_ERROR"]
    assert "no_such_key" not in response.text


def test_app_info_reports_internal_error_without_sql_when_the_table_is_missing(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    missing_table = Table(
        "no_such_table",
        MetaData(),
        Column("key", Text, primary_key=True),
        Column("value", Text, nullable=False),
    )
    monkeypatch.setattr(app_meta_repository, "app_meta", missing_table)

    response = client.post("/graphql", json={"query": APP_INFO_QUERY})

    body = response.json()
    assert [error["extensions"]["code"] for error in body["errors"]] == ["INTERNAL_ERROR"]
    assert "no_such_table" not in response.text
    assert "select" not in response.text.lower()


def test_an_invalid_query_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ nope }"})

    body = response.json()
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]


def test_the_old_schema_version_field_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ appInfo { schemaVersion } }"})

    body = response.json()
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]


def test_app_info_survives_a_dropped_pooled_connection(client: TestClient) -> None:
    assert client.post("/graphql", json={"query": APP_INFO_QUERY}).status_code == 200
    admin = create_engine(get_database_url(), isolation_level="AUTOCOMMIT")
    with admin.connect() as connection:
        connection.execute(
            text(
                "select pg_terminate_backend(pid) from pg_stat_activity "
                "where datname = current_database() and pid <> pg_backend_pid()"
            )
        )
    admin.dispose()

    response = client.post("/graphql", json={"query": APP_INFO_QUERY})

    assert "errors" not in response.json()


def test_app_info_reports_database_unavailable_when_a_lock_blocks_the_query(
    client: TestClient,
) -> None:
    admin = create_engine(get_database_url())
    with admin.begin() as connection:
        connection.execute(text("lock table app_meta in access exclusive mode"))

        response = client.post("/graphql", json={"query": APP_INFO_QUERY})
    admin.dispose()

    body = response.json()
    assert [error["extensions"]["code"] for error in body["errors"]] == ["DATABASE_UNAVAILABLE"]


def test_cors_allows_the_frontend_origin(client: TestClient) -> None:
    origin = os.environ.get("FRONTEND_ORIGIN") or "http://localhost:3000"

    response = client.options(
        "/graphql",
        headers={"Origin": origin, "Access-Control-Request-Method": "POST"},
    )

    assert response.headers["access-control-allow-origin"] == origin


def test_cors_refuses_any_other_origin(client: TestClient) -> None:
    response = client.options(
        "/graphql",
        headers={"Origin": "http://evil.example", "Access-Control-Request-Method": "POST"},
    )

    assert "access-control-allow-origin" not in response.headers
