import pytest
from fastapi.testclient import TestClient

from app.main import app

APP_TITLE = "AI Food Recommendation API"


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


def test_openapi_document_carries_the_app_title(client: TestClient) -> None:
    response = client.get("/openapi.json")

    assert response.json()["info"]["title"] == APP_TITLE
