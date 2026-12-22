import time
from collections.abc import Callable, Iterator, Sequence

import pytest
from conftest import RowFactory, WorkbookWriter, use_database
from fastapi.testclient import TestClient
from graphql.validation import OverlappingFieldsCanBeMergedRule
from sqlalchemy import Connection, text

from app import importer
from app.catalog import Restaurant
from app.db import get_engine
from app.main import app
from app.repositories import catalog as catalog_repository
from app.repositories.catalog import WriteCounts

Importer = Callable[[dict[str, int]], None]

DISH_QUERY = "query Dish($id: ID!) { dish(id: $id) { id name spiceLevel } }"
FIRST_LEVELS = {"Món không cay": 0, "Món ít cay": 1, "Món cay vừa": 2, "Món rất cay": 3}
SECOND_LEVELS = {"Món không cay": 3, "Món ít cay": 2, "Món cay vừa": 1, "Món rất cay": 0}
INVALID_IDS = [
    "abc",
    "0",
    "05",
    "-1",
    "9223372036854775808",
    "",
    "5\n",
    "١",
    "1" * 10_000,
    "1 or 1=1",
]
UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)


@pytest.fixture
def unreachable_database() -> Iterator[None]:
    with use_database(UNREACHABLE_URL):
        yield


@pytest.fixture
def import_levels(
    migrated_database: str,
    header: list[str],
    make_row: RowFactory,
    write_workbook: WorkbookWriter,
) -> Importer:
    def run(levels: dict[str, int]) -> None:
        rows = [make_row(ten_mon=name, do_cay=level) for name, level in levels.items()]
        assert importer.main([str(write_workbook([header, *rows])), "--no-geocode"]) == 0

    return run


def dish_ids() -> dict[str, str]:
    with get_engine().connect() as connection:
        rows = connection.execute(text("select name, id from dishes"))
        return {name: str(dish_id) for name, dish_id in rows}


def post_dish(client: TestClient, dish_id: str, headers: dict[str, str] | None = None) -> dict:
    response = client.post(
        "/graphql",
        json={"query": DISH_QUERY, "variables": {"id": dish_id}},
        headers=headers,
    )
    return response.json()


def reply(dish_id: str, name: str, level: int) -> dict:
    return {"data": {"dish": {"id": dish_id, "name": name, "spiceLevel": level}}}


def codes_of(body: dict) -> list[str]:
    return [error["extensions"]["code"] for error in body["errors"]]


def test_dish_returns_the_level_of_the_latest_import(
    client: TestClient, import_levels: Importer
) -> None:
    import_levels(FIRST_LEVELS)
    ids = dish_ids()
    for name, level in FIRST_LEVELS.items():
        assert post_dish(client, ids[name]) == reply(ids[name], name, level)

    import_levels(SECOND_LEVELS)

    for name, level in SECOND_LEVELS.items():
        assert post_dish(client, ids[name]) == reply(ids[name], name, level)


def test_dish_returns_a_hidden_dish(client: TestClient, import_levels: Importer) -> None:
    import_levels(FIRST_LEVELS)
    dish_id = dish_ids()["Món rất cay"]

    import_levels({"Món không cay": 0})

    with get_engine().connect() as connection:
        hidden = connection.execute(
            text("select hidden from dishes where id = :id"), {"id": int(dish_id)}
        ).scalar_one()
    assert hidden is True
    assert post_dish(client, dish_id) == reply(dish_id, "Món rất cay", 3)


@pytest.mark.parametrize("headers", [None, {"Authorization": "Bearer not-a-real-token"}])
def test_dish_ignores_the_token(
    client: TestClient, import_levels: Importer, headers: dict[str, str] | None
) -> None:
    import_levels({"Món cay vừa": 2})
    dish_id = dish_ids()["Món cay vừa"]

    assert post_dish(client, dish_id, headers) == reply(dish_id, "Món cay vừa", 2)


@pytest.mark.parametrize("dish_id", INVALID_IDS)
@pytest.mark.parametrize("database", ["migrated_database", "unreachable_database"])
def test_dish_rejects_an_invalid_id_before_reading_the_database(
    client: TestClient, request: pytest.FixtureRequest, database: str, dish_id: str
) -> None:
    request.getfixturevalue(database)

    body = post_dish(client, dish_id)

    assert body["data"] == {"dish": None}
    assert codes_of(body) == ["BAD_REQUEST"]
    assert [error["message"] for error in body["errors"]] == ["Invalid id"]


@pytest.mark.usefixtures("migrated_database")
@pytest.mark.parametrize("dish_id", ["1", "9223372036854775807"])
def test_dish_reports_not_found(client: TestClient, dish_id: str) -> None:
    body = post_dish(client, dish_id)

    assert body["data"] == {"dish": None}
    assert codes_of(body) == ["NOT_FOUND"]
    assert [error["message"] for error in body["errors"]] == ["Dish not found"]


@pytest.mark.usefixtures("unreachable_database")
def test_dish_reports_database_unavailable(client: TestClient) -> None:
    response = client.post("/graphql", json={"query": DISH_QUERY, "variables": {"id": "1"}})

    assert codes_of(response.json()) == ["DATABASE_UNAVAILABLE"]
    assert response.json()["data"] == {"dish": None}
    assert "hunter2" not in response.text
    assert "127.0.0.1" not in response.text


def test_dish_returns_the_old_or_the_new_level_during_an_import(
    client: TestClient, import_levels: Importer, monkeypatch: pytest.MonkeyPatch
) -> None:
    import_levels({"Món cay vừa": 1})
    dish_id = dish_ids()["Món cay vừa"]
    write_catalog = catalog_repository.write_catalog
    during: list[dict] = []

    def query_before_commit(connection: Connection, items: Sequence[Restaurant]) -> WriteCounts:
        counts = write_catalog(connection, items)
        during.append(post_dish(client, dish_id))
        return counts

    monkeypatch.setattr(catalog_repository, "write_catalog", query_before_commit)

    import_levels({"Món cay vừa": 3})

    assert during == [reply(dish_id, "Món cay vừa", 1)]
    assert post_dish(client, dish_id) == reply(dish_id, "Món cay vừa", 3)


def aliased_dishes(count: int) -> str:
    fields = " ".join(f'a{index}: dish(id: "1") {{ id }}' for index in range(count))
    return f"{{ {fields} }}"


@pytest.mark.usefixtures("unreachable_database")
def test_a_request_with_more_than_100_aliases_is_refused_before_reading_the_database(
    client: TestClient,
) -> None:
    body = client.post("/graphql", json={"query": aliased_dishes(101)}).json()

    assert body["data"] is None
    assert codes_of(body) == ["BAD_REQUEST"]


def test_a_request_with_100_aliases_is_answered(client: TestClient) -> None:
    fields = " ".join(f"a{index}: health" for index in range(100))

    body = client.post("/graphql", json={"query": f"{{ {fields} }}"}).json()

    assert body == {"data": {f"a{index}": "ok" for index in range(100)}}


@pytest.fixture(params=[None, "on"])
def introspection(request: pytest.FixtureRequest, monkeypatch: pytest.MonkeyPatch) -> None:
    if request.param is None:
        monkeypatch.delenv("GRAPHQL_INTROSPECTION", raising=False)
    else:
        monkeypatch.setenv("GRAPHQL_INTROSPECTION", request.param)


@pytest.fixture
def slow_rule_raises(monkeypatch: pytest.MonkeyPatch) -> None:
    def fail(*_args: object) -> None:
        raise AssertionError("OverlappingFieldsCanBeMergedRule ran")

    monkeypatch.setattr(OverlappingFieldsCanBeMergedRule, "__init__", fail)


def conflicting_aliases(repeats: int) -> str:
    left, right = "x: dbSchemaVersion " * repeats, "x: __typename " * repeats
    return f"{{ a: appInfo {{ {left} }} a: appInfo {{ {right} }} }}"


def conflicting_arguments(repeats: int) -> str:
    left, right = "dbSchemaVersion(a: 1) " * repeats, "dbSchemaVersion(a: 2) " * repeats
    return f"{{ appInfo {{ {left} }} appInfo {{ {right} }} }}"


@pytest.mark.usefixtures("introspection", "slow_rule_raises")
@pytest.mark.parametrize("query", [conflicting_aliases(50), conflicting_arguments(50)])
def test_an_oversized_request_is_refused_before_its_fields_are_compared(
    client: TestClient, query: str
) -> None:
    body = client.post("/graphql", json={"query": query}).json()

    assert body["data"] is None
    assert codes_of(body) == ["BAD_REQUEST"]


@pytest.mark.usefixtures("introspection")
def test_a_request_with_more_than_100_fields_is_refused(client: TestClient) -> None:
    body = client.post("/graphql", json={"query": f"{{ {'health ' * 101} }}"}).json()

    assert body["data"] is None
    assert codes_of(body) == ["BAD_REQUEST"]
    assert body["errors"][0]["message"] == "101 fields found. Allowed: 100"


@pytest.mark.usefixtures("introspection")
def test_a_request_with_100_fields_is_answered(client: TestClient) -> None:
    body = client.post("/graphql", json={"query": f"{{ {'health ' * 100} }}"}).json()

    assert body == {"data": {"health": "ok"}}


def test_fields_inside_a_fragment_count_toward_the_limit(client: TestClient) -> None:
    query = f"{{ ...many }} fragment many on Query {{ {'health ' * 101} }}"

    body = client.post("/graphql", json={"query": query}).json()

    assert body["data"] is None
    assert codes_of(body) == ["BAD_REQUEST"]


def doubled_spreads(levels: int) -> str:
    fragments = " ".join(
        f"fragment f{level} on Query {{ ...f{level + 1} ...f{level + 1} }}"
        for level in range(levels)
    )
    return f"{{ ...f0 }} {fragments} fragment f{levels} on Query {{ health }}"


def test_nested_fragment_spreads_are_validated_quickly(client: TestClient) -> None:
    started = time.monotonic()

    body = client.post("/graphql", json={"query": doubled_spreads(22)}).json()

    assert body == {"data": {"health": "ok"}}
    assert time.monotonic() - started < 2


@pytest.mark.usefixtures("unreachable_database")
def test_aliases_inside_a_fragment_count_toward_the_limit(client: TestClient) -> None:
    fields = aliased_dishes(101).removeprefix("{").removesuffix("}")
    query = f"{{ ...many }} fragment many on Query {{ {fields} }}"

    body = client.post("/graphql", json={"query": query}).json()

    assert body["data"] is None
    assert codes_of(body) == ["BAD_REQUEST"]
