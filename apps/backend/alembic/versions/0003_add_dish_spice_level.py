import re
import unicodedata

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None

SPICY_NAME = re.compile(
    unicodedata.normalize("NFC", r"(?<![^\W_])(?:cay|ớt)(?![^\W_])"), re.IGNORECASE
)

dishes = sa.table(
    "dishes",
    sa.column("id", sa.BigInteger()),
    sa.column("name", sa.Text()),
    sa.column("spice_level", sa.Integer()),
)


def upgrade() -> None:
    op.add_column(
        "dishes",
        sa.Column("spice_level", sa.Integer(), nullable=False, server_default=sa.text("0")),
    )
    op.alter_column("dishes", "spice_level", server_default=None)
    op.create_check_constraint("dishes_spice_level_range", "dishes", "spice_level between 0 and 3")
    connection = op.get_bind()
    spicy_ids = [
        dish_id
        for dish_id, name in connection.execute(sa.select(dishes.c.id, dishes.c.name))
        if SPICY_NAME.search(unicodedata.normalize("NFC", name))
    ]
    connection.execute(
        sa.update(dishes)
        .where(
            dishes.c.id
            == sa.func.any(
                sa.bindparam("spicy_ids", spicy_ids, type_=postgresql.ARRAY(sa.BigInteger()))
            )
        )
        .values(spice_level=2)
    )
