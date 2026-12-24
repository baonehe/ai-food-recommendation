import os
import time
from uuid import uuid4

from sqlalchemy import BigInteger, all_, create_engine, literal, text, update
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.engine import make_url
from sqlalchemy.exc import DBAPIError

from app.repositories.catalog import dishes

SERVER = make_url(os.environ["DATABASE_URL"])
EXCEL_DATA_ROWS = 1048575


def report(label, error):
    print(
        f"{label}: {type(error).__name__} sqlstate={getattr(error.orig, 'sqlstate', None)} "
        f"statement_is_none={error.statement is None} "
        f"connection_invalidated={error.connection_invalidated}",
        flush=True,
    )


def hide_all_but(engine, count):
    ids = literal(list(range(1, count + 1)), ARRAY(BigInteger))
    statement = (
        update(dishes)
        .where(dishes.c.hidden.is_(False), dishes.c.id != all_(ids))
        .values(hidden=True)
        .returning(dishes.c.id)
    )
    with engine.connect() as connection:
        started = time.monotonic()
        hidden = len(connection.execute(statement).all())
        print(f"array of {count} ids: {hidden} hidden, {time.monotonic() - started:.2f} s")
        connection.rollback()


name = f"test_{uuid4().hex}"
admin = create_engine(SERVER, isolation_level="AUTOCOMMIT")
with admin.connect() as connection:
    connection.execute(text(f'create database "{name}"'))
engine = create_engine(
    SERVER.set(database=name), connect_args={"options": "-c statement_timeout=5000"}
)
try:
    with engine.begin() as connection:
        connection.execute(text("create table parent (id int primary key)"))
        connection.execute(
            text("create table child (id int references parent deferrable initially deferred)")
        )
        connection.execute(
            text("create table dishes (id bigint primary key, hidden boolean not null)")
        )
        connection.execute(
            text("insert into dishes select n, false from generate_series(1, 1000) n")
        )
    try:
        with engine.begin() as connection:
            connection.execute(text("insert into child values (1)"))
    except DBAPIError as error:
        report("error during the commit", error)
    try:
        with engine.connect() as connection:
            connection.execute(text("select pg_terminate_backend(pg_backend_pid())"))
    except DBAPIError as error:
        report("session ended by the server", error)
    hide_all_but(engine, 0)
    hide_all_but(engine, 999)
    for first in range(1001, EXCEL_DATA_ROWS + 2, 250000):
        with engine.begin() as connection:
            connection.execute(
                text(
                    "insert into dishes select n, false from generate_series("
                    "cast(:first as int), cast(:last as int)) n"
                ),
                {"first": first, "last": min(first + 249999, EXCEL_DATA_ROWS + 1)},
            )
    hide_all_but(engine, EXCEL_DATA_ROWS)
finally:
    engine.dispose()
    with admin.connect() as connection:
        connection.execute(text(f'drop database if exists "{name}" with (force)'))
    admin.dispose()
