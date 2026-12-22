import asyncio
import os
import re
from collections.abc import Callable, Iterator
from datetime import UTC, datetime

import strawberry
from graphql import FieldNode, GraphQLError, ValidationContext, ValidationRule, validate
from graphql.validation import MaxIntrospectionDepthRule, NoSchemaIntrospectionCustomRule
from sqlalchemy.exc import OperationalError
from strawberry.extensions import MaskErrors, SchemaExtension
from strawberry.types import ExecutionContext

from app.repositories import app_meta, catalog
from app.services import app_info, database_status
from app.version import PYPROJECT_PATH, read_project_version

WEEKDAY_NAMES = (
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
)
MONTH_NAMES = (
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
APP_VERSION: str = read_project_version(PYPROJECT_PATH)
APP_META_KEY_PATTERN = re.compile(r"[a-z0-9_]{1,64}")
DISH_ID_PATTERN = re.compile(r"[1-9][0-9]{0,18}")
MAX_DISH_ID = 2**63 - 1
MAX_ALIASES = 100
MAX_FIELDS = 100


def lacks_code(error: GraphQLError) -> bool:
    return "code" not in (error.extensions or {})


class CodedErrors(MaskErrors):
    def __init__(self) -> None:
        super().__init__(should_mask_error=lacks_code)

    def anonymise_error(self, error: GraphQLError) -> GraphQLError:
        if error.original_error is None:
            message, code = error.message, "BAD_REQUEST"
        else:
            message, code = "Internal error", "INTERNAL_ERROR"
        return GraphQLError(
            message,
            nodes=error.nodes,
            source=error.source,
            positions=error.positions,
            path=error.path,
            extensions={"code": code},
        )


class RequestLimit(ValidationRule):
    def __init__(self, context: ValidationContext) -> None:
        super().__init__(context)
        self.aliases = 0
        self.fields = 0

    def enter_field(self, node: FieldNode, *_: object) -> None:
        self.fields += 1
        if node.alias:
            self.aliases += 1

    def leave_document(self, *_: object) -> None:
        if self.aliases > MAX_ALIASES:
            self.report_error(GraphQLError(f"{self.aliases} aliases found. Allowed: {MAX_ALIASES}"))
        elif self.fields > MAX_FIELDS:
            self.report_error(GraphQLError(f"{self.fields} fields found. Allowed: {MAX_FIELDS}"))


def refuse_early(context: ExecutionContext, rule: type[ValidationRule]) -> None:
    if context.graphql_document is None or context.pre_execution_errors:
        return
    refusals = validate(context.schema._schema, context.graphql_document, [rule], max_errors=1)
    if refusals:
        context.pre_execution_errors = refusals


class RequestLimitFirst(SchemaExtension):
    def on_validate(self) -> Iterator[None]:
        refuse_early(self.execution_context, RequestLimit)
        yield


class IntrospectionOffByDefault(SchemaExtension):
    def on_validate(self) -> Iterator[None]:
        context = self.execution_context
        if os.environ.get("GRAPHQL_INTROSPECTION") != "on":
            context.validation_rules = tuple(
                rule for rule in context.validation_rules if rule is not MaxIntrospectionDepthRule
            )
            refuse_early(context, NoSchemaIntrospectionCustomRule)
        yield


async def read_database[T](read: Callable[..., T], *args: object) -> T:
    try:
        return await asyncio.to_thread(read, *args)
    except OperationalError:
        raise GraphQLError(
            "Database unavailable", extensions={"code": "DATABASE_UNAVAILABLE"}
        ) from None


@strawberry.type
class AppInfo:
    db_schema_version: str


@strawberry.type
class Dish:
    id: strawberry.ID
    name: str
    spice_level: int


@strawberry.type
class Query:
    @strawberry.field
    async def app_info(self) -> AppInfo:
        return AppInfo(db_schema_version=await read_database(app_info.get_schema_version))

    @strawberry.field
    def health(self) -> str:
        return "ok"

    @strawberry.field
    async def database_reachable(self) -> bool:
        return await database_status.is_reachable()

    @strawberry.field
    def server_time(self) -> str:
        return datetime.now(UTC).isoformat()

    @strawberry.field
    def server_date(self) -> str:
        return datetime.now(UTC).date().isoformat()

    @strawberry.field
    def server_weekday(self) -> str:
        return WEEKDAY_NAMES[datetime.now(UTC).weekday()]

    @strawberry.field
    def server_year(self) -> int:
        return datetime.now(UTC).year

    @strawberry.field
    def server_month(self) -> str:
        return MONTH_NAMES[datetime.now(UTC).month - 1]

    @strawberry.field
    def app_version(self) -> str:
        return APP_VERSION

    @strawberry.field
    async def app_meta(self, key: str) -> str | None:
        if APP_META_KEY_PATTERN.fullmatch(key) is None:
            raise GraphQLError("Invalid key", extensions={"code": "BAD_REQUEST"})
        return await read_database(app_meta.get_value, key)

    @strawberry.field
    async def dish(self, id: strawberry.ID) -> Dish | None:
        if DISH_ID_PATTERN.fullmatch(id) is None or int(id) > MAX_DISH_ID:
            raise GraphQLError("Invalid id", extensions={"code": "BAD_REQUEST"})
        record = await read_database(catalog.get_dish, int(id))
        if record is None:
            raise GraphQLError("Dish not found", extensions={"code": "NOT_FOUND"})
        return Dish(
            id=strawberry.ID(str(record.id)), name=record.name, spice_level=record.spice_level
        )


schema = strawberry.Schema(
    query=Query,
    extensions=[CodedErrors, RequestLimitFirst, IntrospectionOffByDefault],
)
