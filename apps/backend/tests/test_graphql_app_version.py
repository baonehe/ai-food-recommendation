import tomllib
from collections.abc import Iterator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.db import get_engine
from app.main import app

APP_VERSION_QUERY = "{ appVersion }"
UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"
BACKEND_PYPROJECT = Path(__file__).resolve().parents[1] / "pyproject.toml"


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


def project_version() -> str:
    return tomllib.loads(BACKEND_PYPROJECT.read_text())["project"]["version"]


def test_app_version_is_the_project_version_in_pyproject(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": APP_VERSION_QUERY})

    assert response.status_code == 200
    body = response.json()
    assert "errors" not in body
    assert body["data"]["appVersion"] == project_version()


def test_app_version_equals_the_openapi_info_version(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": APP_VERSION_QUERY})

    openapi_version = client.get("/openapi.json").json()["info"]["version"]
    assert response.json()["data"]["appVersion"] == openapi_version


@pytest.mark.usefixtures("unreachable_database")
def test_app_version_returns_when_the_database_refuses_connections(
    client: TestClient,
) -> None:
    response = client.post("/graphql", json={"query": APP_VERSION_QUERY})

    body = response.json()
    assert "errors" not in body
    assert body["data"]["appVersion"] == project_version()


def test_app_version_with_a_sub_selection_reports_bad_request(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": "{ appVersion { x } }"})

    body = response.json()
    assert body["data"] is None
    assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]
    assert "must not have a selection" in body["errors"][0]["message"]
