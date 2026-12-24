import os
from functools import lru_cache

from sqlalchemy import Engine, create_engine
from sqlalchemy.exc import DBAPIError, OperationalError


def get_database_url() -> str:
    return os.environ["DATABASE_URL"]


@lru_cache
def get_engine() -> Engine:
    return create_engine(
        get_database_url(),
        connect_args={
            "connect_timeout": 3,
            "tcp_user_timeout": 5000,
            "options": "-c statement_timeout=5000 -c lock_timeout=2000",
        },
        pool_pre_ping=True,
    )


def is_unavailable(error: DBAPIError) -> bool:
    never_connected = (
        isinstance(error, OperationalError)
        and error.statement is None
        and getattr(error.orig, "sqlstate", None) is None
    )
    return error.connection_invalidated or never_connected
