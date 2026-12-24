import os
import time
from uuid import uuid4

from sqlalchemy import BigInteger, create_engine, func, literal, text, update
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.engine import make_url
from sqlalchemy.exc import DBAPIError

from app.db import is_unavailable
from app.repositories.catalog import dishes, metadata, restaurants

STORED = 70000
SERVER = make_url(os.environ["DATABASE_URL"])


def one_bind_per_id(table, ids):
    return table.c.id.not_in(ids)


def one_array_bind(table, ids):
    return table.c.id != func.all(literal(ids, ARRAY(BigInteger)))


def attempt(engine, table, condition, count):
    statement = (
        update(table)
        .where(table.c.hidden.is_(False), condition(table, list(range(1, count + 1))))
        .values(hidden=True)
        .returning(table.c.id)
    )
    started = time.monotonic()
    label = f"{table.name} {condition.__name__} {count}"
    with engine.connect() as connection:
        try:
            hidden = len(connection.execute(statement).all())
            print(f"{label}: {hidden} hidden, {time.monotonic() - started:.2f} s", flush=True)
        except DBAPIError as error:
            print(
                f"{label}: {type(error).__name__} sqlstate={getattr(error.orig, 'sqlstate', None)} "
                f"connection_invalidated={error.connection_invalidated} "
                f"statement_is_none={error.statement is None} "
                f"is_unavailable={is_unavailable(error)} | {str(error.orig)[:160]}",
                flush=True,
            )
        connection.rollback()
        print(f"  same connection answers: {connection.execute(text('select 1')).scalar_one()}")


name = f"test_{uuid4().hex}"
admin = create_engine(SERVER, isolation_level="AUTOCOMMIT")
with admin.connect() as connection:
    connection.execute(text(f'create database "{name}"'))
engine = create_engine(
    SERVER.set(database=name),
    connect_args={"options": "-c statement_timeout=5000 -c lock_timeout=2000"},
)
try:
    metadata.create_all(engine)
    with engine.begin() as connection:
        connection.execute(
            text(
                "insert into restaurants (id, code, name, address, ward, style, hours_known, "
                "hidden, updated_at) select n, 'quan-' || n, 'Quán', 'Đường', 'Phường', "
                "'Bình dân', true, false, now() from generate_series(1, :stored) n"
            ),
            {"stored": STORED},
        )
        connection.execute(
            text(
                "insert into dishes (id, restaurant_id, name, dish_type, vegetarian, "
                "spice_level, hidden) select n, n, 'Món ' || n, 'Cơm', false, 0, false "
                "from generate_series(1, :stored) n"
            ),
            {"stored": STORED},
        )
    for table in (dishes, restaurants):
        for count in (65534, 65535):
            attempt(engine, table, one_bind_per_id, count)
        attempt(engine, table, one_array_bind, 65535)
finally:
    engine.dispose()
    with admin.connect() as connection:
        connection.execute(text(f'drop database if exists "{name}" with (force)'))
    admin.dispose()
