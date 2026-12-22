import asyncio
import os
import re
from collections.abc import Iterator
from datetime import UTC, datetime

import strawberry
from graphql import GraphQLError, validate
from graphql.validation import MaxIntrospectionDepthRule, NoSchemaIntrospectionCustomRule
from sqlalchemy.exc import OperationalError
from strawberry.extensions import MaskErrors, SchemaExtension

from app.repositories import app_meta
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


class IntrospectionOffByDefault(SchemaExtension):
    def on_validate(self) -> Iterator[None]:
        context = self.execution_context
        if os.environ.get("GRAPHQL_INTROSPECTION") != "on" and context.graphql_document:
            context.validation_rules = tuple(
                rule for rule in context.validation_rules if rule is not MaxIntrospectionDepthRule
            )
            refusals = validate(
                context.schema._schema,
                context.graphql_document,
                [NoSchemaIntrospectionCustomRule],
                max_errors=1,
            )
            if refusals:
                context.pre_execution_errors = refusals
        yield


@strawberry.type
class AppInfo:
    db_schema_version: str


@strawberry.type
class Query:
    @strawberry.field
    async def app_info(self) -> AppInfo:
        try:
            return AppInfo(db_schema_version=await asyncio.to_thread(app_info.get_schema_version))
        except OperationalError:
            raise GraphQLError(
                "Database unavailable", extensions={"code": "DATABASE_UNAVAILABLE"}
            ) from None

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
        try:
            return await asyncio.to_thread(app_meta.get_value, key)
        except OperationalError:
            raise GraphQLError(
                "Database unavailable", extensions={"code": "DATABASE_UNAVAILABLE"}
            ) from None


schema = strawberry.Schema(query=Query, extensions=[CodedErrors, IntrospectionOffByDefault])
