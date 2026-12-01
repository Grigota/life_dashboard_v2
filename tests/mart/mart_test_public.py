"""
Privacy tests for the public views (mart.public_*), the only data the public
Tableau workbook uses. Tableau Public uploads that data and anyone may download it.

Each public view must have exactly the columns listed here. A new column (for example
a money amount added by mistake) fails the test until it is reviewed and added on purpose.
"""
import pytest
from sqlalchemy import text

pytestmark = pytest.mark.db

ALLOWED_COLUMNS = {
    "public_kpis": [
        "month",
        "savings_rate", "savings_rate_change", "capital_growth_pct",
        "family_per_month", "family_change",
        "friends_per_month", "friends_change",
        "other_per_month", "other_change",
        "gym_sessions_per_month", "gym_sessions_change",
        "steps_per_day", "steps_per_day_change",
        "weight_kg", "weight_change",
        "deep_work_hours_per_week", "deep_work_change",
        "active_days_per_week", "active_days_change",
        "hours_per_active_day", "hours_per_active_day_change",
    ],
    "public_capital_allocation": ["month", "capital_group", "share_pct", "share_change"],
}


def get_columns(conn, view):
    return conn.execute(
        text("""
            SELECT column_name FROM information_schema.columns
            WHERE table_schema = 'mart' AND table_name = :view
            ORDER BY ordinal_position
        """),
        {"view": view},
    ).scalars().all()


@pytest.mark.parametrize("view", sorted(ALLOWED_COLUMNS))
def test_public_view_has_only_allowed_columns(db_conn, view):
    assert get_columns(db_conn, view) == ALLOWED_COLUMNS[view]


def test_every_public_view_is_reviewed(db_conn):
    # A new mart.public_* view must be added to ALLOWED_COLUMNS before it can pass.
    views = db_conn.execute(
        text("""
            SELECT table_name FROM information_schema.views
            WHERE table_schema = 'mart' AND table_name LIKE 'public\\_%'
        """)
    ).scalars().all()
    assert sorted(views) == sorted(ALLOWED_COLUMNS)
