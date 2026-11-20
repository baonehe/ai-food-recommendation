<%!
def dq(value: object) -> str:
    return repr(value).replace("'", '"')
%>\
"""${message}

Revision ID: ${up_revision}
% if down_revision is not None:
Revises: ${down_revision | comma,n}
% else:
Revises:
% endif
Create Date: ${create_date}

"""

from collections.abc import Sequence

import sqlalchemy as sa  # noqa: F401
from alembic import op  # noqa: F401
${imports if imports else ""}
revision: str = ${dq(up_revision)}
down_revision: str | Sequence[str] | None = ${dq(down_revision)}
branch_labels: str | Sequence[str] | None = ${dq(branch_labels)}
depends_on: str | Sequence[str] | None = ${dq(depends_on)}


def upgrade() -> None:
    ${upgrades if upgrades else "pass"}
