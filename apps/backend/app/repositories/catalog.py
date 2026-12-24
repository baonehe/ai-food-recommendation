from collections.abc import Sequence
from dataclasses import dataclass

from sqlalchemy import (
    ARRAY,
    BigInteger,
    Boolean,
    Column,
    Connection,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    MetaData,
    Table,
    Text,
    all_,
    delete,
    func,
    insert,
    literal,
    literal_column,
    select,
    update,
)
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.orm import Session
from sqlalchemy.sql.elements import ColumnElement, Label

from app.catalog import Restaurant
from app.db import get_engine

metadata = MetaData()

restaurants = Table(
    "restaurants",
    metadata,
    Column("id", BigInteger, primary_key=True),
    Column("code", Text, nullable=False, unique=True),
    Column("name", Text, nullable=False),
    Column("address", Text, nullable=False),
    Column("ward", Text, nullable=False),
    Column("old_district", Text),
    Column("lat", Float),
    Column("lng", Float),
    Column("style", Text, nullable=False),
    Column("hours_known", Boolean, nullable=False),
    Column("note", Text),
    Column("hidden", Boolean, nullable=False),
    Column("updated_at", DateTime(timezone=True), nullable=False),
)

opening_shifts = Table(
    "opening_shifts",
    metadata,
    Column("restaurant_id", BigInteger, ForeignKey("restaurants.id"), primary_key=True),
    Column("opens_min", Integer, primary_key=True),
    Column("closes_min", Integer, nullable=False),
)

dishes = Table(
    "dishes",
    metadata,
    Column("id", BigInteger, primary_key=True),
    Column("restaurant_id", BigInteger, ForeignKey("restaurants.id"), nullable=False),
    Column("name", Text, nullable=False),
    Column("dish_type", Text, nullable=False),
    Column("vegetarian", Boolean, nullable=False),
    Column("price_min", Integer),
    Column("price_max", Integer),
    Column("spice_level", Integer, nullable=False),
    Column("hidden", Boolean, nullable=False),
)

INSERTED: Label[bool] = literal_column("xmax = 0", Boolean).label("inserted")


@dataclass(frozen=True)
class WriteCounts:
    restaurants_added: int
    restaurants_updated: int
    restaurants_hidden: int
    dishes_added: int
    dishes_updated: int
    dishes_hidden: int


@dataclass(frozen=True)
class DishRecord:
    id: int
    name: str
    spice_level: int


def get_dish(dish_id: int) -> DishRecord | None:
    with Session(get_engine()) as session:
        row = session.execute(
            select(dishes.c.id, dishes.c.name, dishes.c.spice_level).where(dishes.c.id == dish_id)
        ).one_or_none()
    return None if row is None else DishRecord(*row)


def stored_coordinates(connection: Connection) -> dict[str, tuple[float, float]]:
    rows = connection.execute(
        select(restaurants.c.code, restaurants.c.lat, restaurants.c.lng).where(
            restaurants.c.lat.is_not(None), restaurants.c.lng.is_not(None)
        )
    )
    return {code: (lat, lng) for code, lat, lng in rows}


def write_catalog(connection: Connection, items: Sequence[Restaurant]) -> WriteCounts:
    restaurant_ids: list[int] = []
    dish_ids: list[int] = []
    restaurants_added = dishes_added = 0
    for item in items:
        restaurant_id, inserted = _upsert_restaurant(connection, item)
        restaurant_ids.append(restaurant_id)
        restaurants_added += inserted
        connection.execute(
            delete(opening_shifts).where(opening_shifts.c.restaurant_id == restaurant_id)
        )
        if item.shifts:
            connection.execute(
                insert(opening_shifts),
                [
                    {
                        "restaurant_id": restaurant_id,
                        "opens_min": shift.opens_min,
                        "closes_min": shift.closes_min,
                    }
                    for shift in item.shifts
                ],
            )
        for dish in item.dishes:
            statement = pg_insert(dishes).values(
                restaurant_id=restaurant_id,
                name=dish.name,
                dish_type=dish.dish_type,
                vegetarian=dish.vegetarian,
                price_min=dish.price_min,
                price_max=dish.price_max,
                spice_level=dish.spice_level,
                hidden=False,
            )
            statement = statement.on_conflict_do_update(
                index_elements=[dishes.c.restaurant_id, dishes.c.name],
                set_={
                    "dish_type": statement.excluded.dish_type,
                    "vegetarian": statement.excluded.vegetarian,
                    "price_min": statement.excluded.price_min,
                    "price_max": statement.excluded.price_max,
                    "spice_level": statement.excluded.spice_level,
                    "hidden": False,
                },
            )
            dish_id, dish_inserted = connection.execute(
                statement.returning(dishes.c.id, INSERTED)
            ).one()
            dish_ids.append(dish_id)
            dishes_added += dish_inserted
    restaurants_hidden = connection.execute(
        update(restaurants)
        .where(restaurants.c.hidden.is_(False), _not_among(restaurants.c.id, restaurant_ids))
        .values(hidden=True, updated_at=func.now())
        .returning(restaurants.c.id)
    ).all()
    dishes_hidden = connection.execute(
        update(dishes)
        .where(dishes.c.hidden.is_(False), _not_among(dishes.c.id, dish_ids))
        .values(hidden=True)
        .returning(dishes.c.id)
    ).all()
    return WriteCounts(
        restaurants_added=restaurants_added,
        restaurants_updated=len(restaurant_ids) - restaurants_added,
        restaurants_hidden=len(restaurants_hidden),
        dishes_added=dishes_added,
        dishes_updated=len(dish_ids) - dishes_added,
        dishes_hidden=len(dishes_hidden),
    )


def _upsert_restaurant(connection: Connection, item: Restaurant) -> tuple[int, bool]:
    statement = pg_insert(restaurants).values(
        code=item.code,
        name=item.name,
        address=item.address,
        ward=item.ward,
        old_district=item.old_district,
        lat=item.lat,
        lng=item.lng,
        style=item.style,
        hours_known=item.shifts is not None,
        note=item.note,
        hidden=False,
        updated_at=func.now(),
    )
    statement = statement.on_conflict_do_update(
        index_elements=[restaurants.c.code],
        set_={
            "name": statement.excluded.name,
            "address": statement.excluded.address,
            "ward": statement.excluded.ward,
            "old_district": statement.excluded.old_district,
            "lat": statement.excluded.lat,
            "lng": statement.excluded.lng,
            "style": statement.excluded.style,
            "hours_known": statement.excluded.hours_known,
            "note": statement.excluded.note,
            "hidden": False,
            "updated_at": func.now(),
        },
    )
    restaurant_id, inserted = connection.execute(
        statement.returning(restaurants.c.id, INSERTED)
    ).one()
    return restaurant_id, inserted


def _not_among(column: Column[int], ids: Sequence[int]) -> ColumnElement[bool]:
    return column != all_(literal(ids, ARRAY(BigInteger)))
