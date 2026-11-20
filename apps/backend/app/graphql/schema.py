from datetime import UTC, datetime

import strawberry
from graphql import GraphQLError
from sqlalchemy.exc import OperationalError
from strawberry.extensions import MaskErrors

from app.services import app_info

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


@strawberry.type
class AppInfo:
    schema_version: str


@strawberry.type
class Query:
    @strawberry.field
    def app_info(self) -> AppInfo:
        try:
            return AppInfo(schema_version=app_info.get_schema_version())
        except OperationalError:
            raise GraphQLError(
                "Database unavailable", extensions={"code": "DATABASE_UNAVAILABLE"}
            ) from None

    @strawberry.field
    def health(self) -> str:
        return "ok"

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


schema = strawberry.Schema(query=Query, extensions=[CodedErrors])
