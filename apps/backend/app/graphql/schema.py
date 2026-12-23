import asyncio
import os
import re
from collections.abc import Callable, Iterator
from datetime import UTC, datetime
from functools import lru_cache
from typing import Any, cast

import strawberry
from graphql import (
    GraphQLError,
    ListValueNode,
    ObjectValueNode,
    SelectionSetNode,
    ValidationContext,
    ValidationRule,
    validate,
)
from graphql.validation import (
    MaxIntrospectionDepthRule,
    NoSchemaIntrospectionCustomRule,
    OverlappingFieldsCanBeMergedRule,
)
from graphql.validation.rules import overlapping_fields_can_be_merged
from sqlalchemy.exc import OperationalError
from strawberry.extensions import MaskErrors, SchemaExtension
from strawberry.types import ExecutionContext
from strawberry.types.execution import ParseOptions
from strawberry.utils.logging import StrawberryLogger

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
MAX_TOKENS = 1_000
MAX_PARTS = 100
MAX_MESSAGE_CHARACTERS = 1_000
MAX_LOGGED_CHARACTERS = 300

overlapping_fields_can_be_merged.MAX_FIELD_COMPARISONS = 5_000
overlapping_fields_can_be_merged.stringify_value = lru_cache(maxsize=MAX_PARTS)(
    overlapping_fields_can_be_merged.stringify_value
)


def lacks_code(error: GraphQLError) -> bool:
    return "code" not in (error.extensions or {})


class CodedErrors(MaskErrors):
    def __init__(self) -> None:
        super().__init__(should_mask_error=lacks_code)

    def anonymise_error(self, error: GraphQLError) -> GraphQLError:
        if error.original_error is None:
            message, code = error.message[:MAX_MESSAGE_CHARACTERS], "BAD_REQUEST"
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
        self.fields = 0
        self.other_parts = 0

    def enter_field(self, *_: object) -> None:
        self.fields += 1

    def enter_fragment_spread(self, *_: object) -> None:
        self.other_parts += 1

    def enter_inline_fragment(self, *_: object) -> None:
        self.other_parts += 1

    def enter_argument(self, *_: object) -> None:
        self.other_parts += 1

    def enter_list_value(self, node: ListValueNode, *_: object) -> None:
        self.other_parts += 1 + len(node.values)

    def enter_object_value(self, node: ObjectValueNode, *_: object) -> None:
        self.other_parts += 1 + len(node.fields)

    def leave_document(self, *_: object) -> None:
        parts = self.fields + self.other_parts
        if self.fields > MAX_PARTS:
            self.report_error(GraphQLError(f"{self.fields} fields found. Allowed: {MAX_PARTS}"))
        elif parts > MAX_PARTS:
            self.report_error(GraphQLError(f"{parts} parts found. Allowed: {MAX_PARTS}"))


class FieldsByIdentity(dict[Any, Any]):
    def get(self, selection_set: SelectionSetNode, default: Any = None) -> Any:
        return super().get(id(selection_set), default)

    def __setitem__(self, selection_set: SelectionSetNode, fields: Any) -> None:
        super().__setitem__(id(selection_set), fields)


class FieldsCanBeMerged(OverlappingFieldsCanBeMergedRule):
    def __init__(self, context: ValidationContext) -> None:
        super().__init__(context)
        self.cached_fields_and_fragment_spreads = FieldsByIdentity()


class ShortMessages(ValidationRule):
    def __init__(self, context: ValidationContext) -> None:
        super().__init__(context)
        keep = context.on_error

        def keep_short(error: GraphQLError) -> None:
            message = error.message[:MAX_MESSAGE_CHARACTERS]
            keep(GraphQLError(message, error.nodes, original_error=error.original_error))

        cast(Any, context).on_error = keep_short


def refuse_early(context: ExecutionContext, rule: type[ValidationRule]) -> None:
    if context.graphql_document is None or context.pre_execution_errors:
        return
    refusals = validate(context.schema._schema, context.graphql_document, [rule], max_errors=1)
    if refusals:
        context.pre_execution_errors = refusals


class RequestLimitFirst(SchemaExtension):
    def on_parse(self) -> Iterator[None]:
        self.execution_context.parse_options = cast(
            ParseOptions, {"max_tokens": MAX_TOKENS, "no_location": True}
        )
        yield

    def on_validate(self) -> Iterator[None]:
        context = self.execution_context
        context.validation_rules = (
            ShortMessages,
            *(
                FieldsCanBeMerged if rule is OverlappingFieldsCanBeMergedRule else rule
                for rule in context.validation_rules
            ),
        )
        refuse_early(context, RequestLimit)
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
class DatabaseCheckFailures:
    count: int
    since: str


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
    def database_check_failures(self) -> DatabaseCheckFailures:
        failures = database_status.failures
        return DatabaseCheckFailures(count=failures.count, since=failures.since.isoformat())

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


class ShortErrorLog(strawberry.Schema):
    def process_errors(
        self, errors: list[GraphQLError], execution_context: ExecutionContext | None = None
    ) -> None:
        for error in errors:
            cause = error.original_error
            nested_too_deep = error.path is None and isinstance(cause, RecursionError)
            StrawberryLogger.logger.error(
                error.message[:MAX_LOGGED_CHARACTERS],
                exc_info=None if nested_too_deep else cause,
            )


schema = ShortErrorLog(
    query=Query,
    extensions=[CodedErrors, RequestLimitFirst, IntrospectionOffByDefault],
)
