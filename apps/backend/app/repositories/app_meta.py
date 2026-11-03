from sqlalchemy import Column, MetaData, Table, Text, select
from sqlalchemy.orm import Session

from app.db import get_engine

app_meta = Table(
    "app_meta",
    MetaData(),
    Column("key", Text, primary_key=True),
    Column("value", Text, nullable=False),
)


def get_value(key: str) -> str | None:
    with Session(get_engine()) as session:
        return session.execute(
            select(app_meta.c.value).where(app_meta.c.key == key)
        ).scalar_one_or_none()
