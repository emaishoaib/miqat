"""add khutbah to prayer times

Revision ID: c81d5e2f7a36
Revises: a3f1c7d92e40
Create Date: 2026-12-31 18:45:00.000000
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "c81d5e2f7a36"
down_revision: str | None = "a3f1c7d92e40"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("prayer_times", sa.Column("khutbah", sa.Time(), nullable=True))


def downgrade() -> None:
    op.drop_column("prayer_times", "khutbah")
