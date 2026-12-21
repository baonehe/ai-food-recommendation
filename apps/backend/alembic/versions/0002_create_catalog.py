import sqlalchemy as sa
from alembic import op

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "restaurants",
        sa.Column("id", sa.BigInteger(), sa.Identity(), primary_key=True),
        sa.Column("code", sa.Text(), nullable=False, unique=True),
        sa.Column("name", sa.Text(), nullable=False),
        sa.Column("address", sa.Text(), nullable=False),
        sa.Column("ward", sa.Text(), nullable=False),
        sa.Column("old_district", sa.Text(), nullable=True),
        sa.Column("lat", sa.Float(), nullable=True),
        sa.Column("lng", sa.Float(), nullable=True),
        sa.Column("style", sa.Text(), nullable=False),
        sa.Column("hours_known", sa.Boolean(), nullable=False),
        sa.Column("note", sa.Text(), nullable=True),
        sa.Column("hidden", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint("(lat is null) = (lng is null)", name="restaurants_lat_lng_together"),
    )
    op.create_table(
        "opening_shifts",
        sa.Column(
            "restaurant_id",
            sa.BigInteger(),
            sa.ForeignKey("restaurants.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column("opens_min", sa.Integer(), primary_key=True),
        sa.Column("closes_min", sa.Integer(), nullable=False),
        sa.CheckConstraint("opens_min between 0 and 1439", name="opening_shifts_opens_range"),
        sa.CheckConstraint("closes_min between 1 and 1440", name="opening_shifts_closes_range"),
        sa.CheckConstraint("closes_min <> opens_min", name="opening_shifts_not_empty"),
    )
    op.create_table(
        "dishes",
        sa.Column("id", sa.BigInteger(), sa.Identity(), primary_key=True),
        sa.Column(
            "restaurant_id",
            sa.BigInteger(),
            sa.ForeignKey("restaurants.id"),
            nullable=False,
        ),
        sa.Column("name", sa.Text(), nullable=False),
        sa.Column("dish_type", sa.Text(), nullable=False),
        sa.Column("vegetarian", sa.Boolean(), nullable=False),
        sa.Column("price_min", sa.Integer(), nullable=True),
        sa.Column("price_max", sa.Integer(), nullable=True),
        sa.Column("hidden", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.UniqueConstraint("restaurant_id", "name", name="dishes_restaurant_name_key"),
        sa.CheckConstraint("price_min > 0", name="dishes_price_min_positive"),
        sa.CheckConstraint(
            "price_max is null or (price_min is not null and price_max >= price_min)",
            name="dishes_price_range",
        ),
    )
