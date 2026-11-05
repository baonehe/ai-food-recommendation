import importlib
import tomllib
from collections.abc import Iterator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

import app.main as main_module
import app.version as version_module
from app.main import app
from app.version import read_project_version

BACKEND_PYPROJECT = Path(__file__).resolve().parents[1] / "pyproject.toml"


@pytest.fixture
def client_for_version_9_9_9(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> Iterator[TestClient]:
    pyproject = tmp_path / "pyproject.toml"
    pyproject.write_text('[project]\nname = "x"\nversion = "9.9.9"\n')
    monkeypatch.setattr(version_module, "PYPROJECT_PATH", pyproject)
    importlib.reload(main_module)
    yield TestClient(main_module.app)
    monkeypatch.undo()
    importlib.reload(main_module)


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


def test_openapi_document_carries_the_project_version(client: TestClient) -> None:
    expected = tomllib.loads(BACKEND_PYPROJECT.read_text())["project"]["version"]

    response = client.get("/openapi.json")

    assert response.json()["info"]["version"] == expected


def test_app_built_from_a_pyproject_with_version_9_9_9_reports_it_in_openapi(
    client_for_version_9_9_9: TestClient,
) -> None:
    response = client_for_version_9_9_9.get("/openapi.json")

    assert response.json()["info"]["version"] == "9.9.9"


def test_read_project_version_returns_the_version_in_the_file(tmp_path: Path) -> None:
    pyproject = tmp_path / "pyproject.toml"
    pyproject.write_text('[project]\nname = "x"\nversion = "9.9.9"\n')

    assert read_project_version(pyproject) == "9.9.9"


def test_read_project_version_raises_lookup_error_without_a_project_version(
    tmp_path: Path,
) -> None:
    pyproject = tmp_path / "pyproject.toml"
    pyproject.write_text('[project]\nname = "x"\n')

    with pytest.raises(LookupError):
        read_project_version(pyproject)


def test_read_project_version_raises_file_not_found_for_a_missing_file(tmp_path: Path) -> None:
    with pytest.raises(FileNotFoundError):
        read_project_version(tmp_path / "pyproject.toml")
