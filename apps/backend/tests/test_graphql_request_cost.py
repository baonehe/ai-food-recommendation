import gc
import os
import time
import tracemalloc
from collections.abc import Callable, Iterator
from typing import Any

import pytest
from fastapi.testclient import TestClient
from graphql.validation import OverlappingFieldsCanBeMergedRule
from test_introspection import (
    Ask,
    ask_by_get,
    ask_by_post,
    ask_by_websocket,
    assert_refused,
)

from app.main import app
from app.services import app_info

Shape = Callable[[int], str]


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


@pytest.fixture(autouse=True)
def production_settings(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("GRAPHQL_INTROSPECTION", raising=False)


def nested(levels: int, inner: str) -> str:
    return "{ " + "... { " * levels + inner + " }" * levels + " }"


def conflict(repeats: int) -> str:
    left, right = "x: dbSchemaVersion " * repeats, "x: __typename " * repeats
    return f"a: appInfo {{ {left}}} a: appInfo {{ {right}}}"


@pytest.mark.parametrize("ask", [ask_by_post, ask_by_get, ask_by_websocket])
def test_conflicting_fields_in_nested_inline_fragments_are_refused_within_a_second(
    client: TestClient, ask: Ask
) -> None:
    query = nested(99, conflict(49))
    started = time.monotonic()

    body = ask(client, query)

    elapsed = time.monotonic() - started
    assert_refused(body)
    assert elapsed < 1


SHAPES: dict[str, Shape] = {
    "plain fields": lambda parts: f"{{ {'health ' * parts}}}",
    "nested inline fragments": lambda parts: nested(parts - 1, "health"),
    "fragment spreads": lambda parts: (
        f"{{ {'...f ' * (parts - 1)}}} fragment f on Query {{ health }}"
    ),
    "unknown spreads in inline fragments": lambda parts: nested(
        50, " ".join(f"...f{index}" for index in range(parts - 50))
    ),
    "conflicting fields in inline fragments": lambda parts: nested(parts - 50, conflict(24)),
    "arguments": lambda parts: f"{{ health({'a: 1 ' * (parts - 1)}) }}",
    "list items": lambda parts: f"{{ health(a: [{'1 ' * (parts - 3)}]) }}",
    "object fields": lambda parts: f"{{ health(a: {{ {'b: 1 ' * (parts - 3)}}}) }}",
    "operations": lambda parts: " ".join(f"query q{index} {{ health }}" for index in range(parts)),
}
QUERY_OF_1000_TOKENS = f"query {{ health {'@a ' * 498}}}"
QUERY_OF_1001_TOKENS = f"{{ health {'@a ' * 499}}}"
OVER_A_LIMIT = {name: shape(101) for name, shape in SHAPES.items()} | {
    "tokens": QUERY_OF_1001_TOKENS
}
AT_THE_LIMITS = {name: shape(100) for name, shape in SHAPES.items()} | {
    "tokens": QUERY_OF_1000_TOKENS,
    "arguments of repeated fields": nested(36, "zz(a: $v b: $v c: $v) " * 16),
    "directives in repeated sub-selections": nested(
        56, ("a { " * 13 + f"a {'@a ' * 110}" + "} " * 13) * 3
    ),
}
LONG_TEXTS_IN_REPEATED_FIELDS = nested(75, f'zz(a: "{"é" * 2_600}") ' * 12)
LONG_FIELDS = "".join(f"x: {letter * 3_900} " for letter in "abcdefgh")
LONG_CONFLICTS = nested(77, f"d: dish {{ {LONG_FIELDS}}} " * 2)
LONG_NAME = "q" * 60_000
UNUSED_VARIABLES = " ".join(f"$v{index}: Int" for index in range(190))
LONG_MESSAGES = {
    "conflicting fields": LONG_CONFLICTS,
    "undefined variables": f"query {LONG_NAME} {{ appMeta(key: [{'$a ' * 96}]) }}",
    "unused variables": f"query {LONG_NAME}({UNUSED_VARIABLES}) {{ health }}",
}
LIMIT_MESSAGES = {
    "101 fields found. Allowed: 100",
    "101 parts found. Allowed: 100",
    "Syntax Error: Document contains more than 1000 tokens. Parsing aborted.",
}


@pytest.fixture
def slow_rule_raises(monkeypatch: pytest.MonkeyPatch) -> None:
    def fail(*_args: object) -> None:
        raise AssertionError("OverlappingFieldsCanBeMergedRule ran")

    monkeypatch.setattr(OverlappingFieldsCanBeMergedRule, "__init__", fail)


def messages_of(body: dict[str, Any]) -> set[str]:
    return {error["message"] for error in body.get("errors", [])}


@pytest.mark.usefixtures("slow_rule_raises")
@pytest.mark.parametrize("query", OVER_A_LIMIT.values(), ids=OVER_A_LIMIT.keys())
def test_a_request_over_a_limit_is_refused(client: TestClient, query: str) -> None:
    body = ask_by_post(client, query)

    assert_refused(body)
    assert messages_of(body) <= LIMIT_MESSAGES


@pytest.mark.parametrize("line_breaks", [0, 30_000])
@pytest.mark.parametrize("query", AT_THE_LIMITS.values(), ids=AT_THE_LIMITS.keys())
def test_a_request_at_the_limits_finishes_within_a_second(
    client: TestClient, query: str, line_breaks: int
) -> None:
    started = time.monotonic()

    body = ask_by_post(client, "\n" * line_breaks + query)

    assert time.monotonic() - started < 1
    assert not messages_of(body) & LIMIT_MESSAGES


def test_long_texts_in_repeated_fields_finish_within_a_second(client: TestClient) -> None:
    started = time.monotonic()

    response = client.post("/graphql", json={"query": LONG_TEXTS_IN_REPEATED_FIELDS})

    assert time.monotonic() - started < 1
    assert len(response.request.content) > 60_000
    assert_refused(response.json())


def test_a_request_over_5000_field_comparisons_is_refused(client: TestClient) -> None:
    body = ask_by_post(client, nested(50, "health " * 50))

    assert_refused(body)


def body_of(size: int) -> bytes:
    start, end = b'{"query": "{ health }', b'"}'
    return start + b" " * (size - len(start) - len(end)) + end


def in_chunks(body: bytes) -> Iterator[bytes]:
    yield body[:40_000]
    yield body[40_000:]


@pytest.mark.parametrize("send", [bytes, in_chunks])
def test_a_body_over_64_kb_is_refused(
    client: TestClient, send: Callable[[bytes], bytes | Iterator[bytes]]
) -> None:
    origin = os.environ["FRONTEND_ORIGIN"]
    headers = {"content-type": "application/json", "origin": origin}

    answered = client.post("/graphql", content=send(body_of(65_536)), headers=headers)
    refused = client.post("/graphql", content=send(body_of(65_537)), headers=headers)

    assert answered.json() == {"data": {"health": "ok"}}
    assert refused.status_code == 413
    assert refused.headers["access-control-allow-origin"] == origin


def test_the_error_log_is_short_and_keeps_tracebacks(
    client: TestClient, monkeypatch: pytest.MonkeyPatch, caplog: pytest.LogCaptureFixture
) -> None:
    def fail() -> str:
        raise RuntimeError("no schema version today")

    monkeypatch.setattr(app_info, "get_schema_version", fail)

    ask_by_post(client, f"{{ {'a' * 1_000} }}")
    ask_by_post(client, nested(10, conflict(20)))
    ask_by_post(client, "{ health ")
    refusals = [record.getMessage() for record in caplog.records]
    ask_by_post(client, "{ appInfo { dbSchemaVersion } }")

    assert len(refusals) >= 3
    assert max(len(message) for message in refusals) == 300
    assert "GraphQL request" not in caplog.text
    assert "Traceback" in caplog.text
    assert "RuntimeError: no schema version today" in caplog.text


def test_a_query_nested_too_deep_writes_no_traceback(
    client: TestClient, caplog: pytest.LogCaptureFixture
) -> None:
    body = ask_by_post(client, "{a" * 250)

    assert body["errors"][0]["extensions"]["code"] == "INTERNAL_ERROR"
    assert "maximum recursion depth exceeded" in caplog.text
    assert len(caplog.text) < 1_000


def test_a_resolver_that_recurses_without_end_keeps_its_traceback(
    client: TestClient, monkeypatch: pytest.MonkeyPatch, caplog: pytest.LogCaptureFixture
) -> None:
    def recurse_without_end() -> str:
        return recurse_without_end()

    monkeypatch.setattr(app_info, "get_schema_version", recurse_without_end)

    ask_by_post(client, "{ appInfo { dbSchemaVersion } }")

    assert "Traceback" in caplog.text
    assert "in recurse_without_end" in caplog.text


def test_a_long_error_message_is_cut_in_the_reply(client: TestClient) -> None:
    body = ask_by_post(client, LONG_CONFLICTS)

    assert_refused(body)
    assert max(len(message) for message in messages_of(body)) == 1_000


@pytest.mark.parametrize("query", LONG_MESSAGES.values(), ids=LONG_MESSAGES.keys())
def test_long_error_messages_do_not_stay_in_memory(client: TestClient, query: str) -> None:
    ask_by_post(client, query)
    gc.collect()
    gc.disable()
    tracemalloc.start()
    try:
        body = ask_by_post(client, query)
        kept, _ = tracemalloc.get_traced_memory()
    finally:
        tracemalloc.stop()
        gc.enable()

    assert_refused(body)
    assert kept < 3_000_000


def test_a_long_message_of_an_unexpected_error_stays_hidden(client: TestClient) -> None:
    body = ask_by_post(client, f"query ($v: Int = {'1' * 5_000}) {{ health }}")

    assert "Internal error" in messages_of(body)
    assert not any("digits" in message for message in messages_of(body))


def test_equal_selection_sets_of_two_types_are_checked_apart(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    conflicting = (
        "{ appInfo { x: __typename } appInfo { x: __typename }"
        ' a: dish(id: "1") { x: __typename } a: dish(id: "1") { x: name } }'
    )
    valid = (
        "{ __schema { queryType { name } types { fields { name } fields { name isDeprecated } } } }"
    )

    assert_refused(ask_by_post(client, conflicting))
    monkeypatch.setenv("GRAPHQL_INTROSPECTION", "on")
    assert "errors" not in ask_by_post(client, valid)


def test_an_error_holds_no_locations(client: TestClient) -> None:
    unknown_field = ask_by_post(client, "{ healt }")
    failed_field = ask_by_post(client, '{ dish(id: "abc") { id } }')

    assert unknown_field["errors"] == [
        {
            "message": "Cannot query field 'healt' on type 'Query'. Did you mean 'health'?",
            "extensions": {"code": "BAD_REQUEST"},
        }
    ]
    assert failed_field["errors"] == [
        {"message": "Invalid id", "path": ["dish"], "extensions": {"code": "BAD_REQUEST"}}
    ]
