from collections.abc import Callable
from typing import Any

import pytest
from fastapi.testclient import TestClient
from graphql import get_introspection_query
from graphql.validation import MaxIntrospectionDepthRule
from sqlalchemy import text

from app.db import get_engine
from app.main import app

Ask = Callable[[TestClient, str], dict[str, Any]]


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


@pytest.fixture(autouse=True)
def production_settings(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("GRAPHQL_INTROSPECTION", raising=False)


@pytest.fixture
def slow_rule_raises(monkeypatch: pytest.MonkeyPatch) -> None:
    def fail(*_args: object) -> None:
        raise AssertionError("MaxIntrospectionDepthRule ran")

    monkeypatch.setattr(MaxIntrospectionDepthRule, "__init__", fail)


def ask_by_post(client: TestClient, query: str) -> dict[str, Any]:
    body: dict[str, Any] = client.post("/graphql", json={"query": query}).json()
    return body


def ask_by_get(client: TestClient, query: str) -> dict[str, Any]:
    body: dict[str, Any] = client.get("/graphql", params={"query": query}).json()
    return body


def ask_by_websocket(client: TestClient, query: str) -> dict[str, Any]:
    with client.websocket_connect("/graphql", subprotocols=["graphql-transport-ws"]) as socket:
        socket.send_json({"type": "connection_init"})
        assert socket.receive_json() == {"type": "connection_ack"}
        socket.send_json({"id": "1", "type": "subscribe", "payload": {"query": query}})
        message = socket.receive_json()
    if message["type"] == "error":
        return {"errors": message["payload"]}
    body: dict[str, Any] = message["payload"]
    return body


def nested_fragments_query(levels: int, parent: str = "") -> str:
    fragments = "".join(
        f"fragment F{level} on __Type{{...F{level + 1} ...F{level + 1}}}" for level in range(levels)
    )
    root = "{__schema{queryType{...F0}}}"
    if parent:
        root = f"{{{parent}{root}}}"
    return f"{root}{fragments}fragment F{levels} on __Type{{name}}"


def repeated_aliases_query() -> str:
    steps = [
        ("__Schema", "types"),
        ("__Type", "fields"),
        ("__Field", "type"),
        ("__Type", "ofType"),
        ("__Type", "ofType"),
        ("__Type", "fields"),
        ("__Field", "type"),
    ]
    fragments = ""
    for level, (parent, field) in enumerate(steps):
        inner = "name" if level == len(steps) - 1 else f"...L{level + 1}"
        fragments += f"fragment L{level} on {parent}{{a:{field}{{{inner}}} b:{field}{{{inner}}}}}"
    return f"{{__schema{{...L0}}}}{fragments}"


def conflicting_aliases_query(repeats: int) -> str:
    return f"{{a:__schema{{{'x:b ' * repeats}}}a:__schema{{{'x:c ' * repeats}}}}}"


def assert_refused(body: dict[str, Any]) -> None:
    assert body.get("data") is None
    assert {error["extensions"]["code"] for error in body["errors"]} == {"BAD_REQUEST"}


@pytest.mark.usefixtures("slow_rule_raises")
@pytest.mark.parametrize("ask", [ask_by_post, ask_by_get, ask_by_websocket])
def test_nested_fragments_are_refused(client: TestClient, ask: Ask) -> None:
    assert_refused(ask(client, nested_fragments_query(levels=16)))


@pytest.mark.usefixtures("slow_rule_raises")
def test_a_misplaced_schema_field_does_not_reach_the_slow_rule(client: TestClient) -> None:
    assert_refused(ask_by_post(client, nested_fragments_query(levels=16, parent="health")))


@pytest.mark.parametrize("ask", [ask_by_post, ask_by_get, ask_by_websocket])
def test_conflicting_aliases_are_refused_before_they_are_compared(
    client: TestClient, ask: Ask
) -> None:
    body = ask(client, conflicting_aliases_query(repeats=10))

    assert_refused(body)
    assert sum(len(error.get("locations", [])) for error in body["errors"]) == 1


@pytest.mark.parametrize("ask", [ask_by_post, ask_by_get, ask_by_websocket])
def test_repeated_aliases_are_refused(client: TestClient, ask: Ask) -> None:
    assert_refused(ask(client, repeated_aliases_query()))


@pytest.mark.parametrize("value", ["", "off", "ON", "1", "true", " on"])
def test_only_the_value_on_turns_introspection_on(
    client: TestClient, monkeypatch: pytest.MonkeyPatch, value: str
) -> None:
    monkeypatch.setenv("GRAPHQL_INTROSPECTION", value)

    assert_refused(ask_by_post(client, "{ __schema { queryType { name } } }"))


def test_ordinary_queries_still_answer(client: TestClient) -> None:
    with get_engine().connect() as connection:
        version = connection.execute(
            text("select value from app_meta where key = 'schema_version'")
        ).scalar_one()

    body = ask_by_post(client, "{ __typename health appInfo { dbSchemaVersion } }")

    assert body == {
        "data": {"__typename": "Query", "health": "ok", "appInfo": {"dbSchemaVersion": version}}
    }


def test_the_standard_introspection_query_answers_when_turned_on(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("GRAPHQL_INTROSPECTION", "on")

    body = ask_by_post(client, get_introspection_query())

    assert "errors" not in body
    assert body["data"]["__schema"]["queryType"]["name"] == "Query"
