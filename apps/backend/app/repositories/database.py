import os
import socket
from typing import Any

import psycopg

from app.db import get_engine


def connection_settings() -> dict[str, Any]:
    engine = get_engine()
    _, settings = engine.dialect.create_connect_args(engine.url)
    return {**settings, "connect_timeout": 3}


async def ping(opened: list[psycopg.AsyncConnection[Any]]) -> None:
    connection = await psycopg.AsyncConnection.connect(**connection_settings(), autocommit=True)
    opened.append(connection)
    try:
        await connection.execute("select 1")
    finally:
        await connection.close()


def disconnect(connection: psycopg.AsyncConnection[Any]) -> bool:
    try:
        with socket.socket(fileno=os.dup(connection.fileno())) as duplicate:
            duplicate.shutdown(socket.SHUT_RDWR)
    except OSError:
        connection.pgconn.finish()
        return False
    return True
