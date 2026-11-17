"""
SQL-level tests for mart.social_interactions.

Each test replaces dwh.fact_social_interactions with a few hand-made interactions (inside a
transaction that is rolled back), then checks the view's numbers.
Dates are in 2028-2029 so they can never be confused with real data.
"""
from datetime import date

import pytest
from sqlalchemy import text

pytestmark = pytest.mark.db

DAYS_PER_MONTH = 365.25 / 12


def load_interactions(conn, interactions):
    """interactions: list of (date, category)."""
    conn.execute(text("TRUNCATE dwh.fact_social_interactions"))
    for d, category in interactions:
        conn.execute(
            text("""
                INSERT INTO dwh.fact_social_interactions (date_key, social_category_id)
                SELECT :d, social_category_id
                FROM dwh.dim_social_category WHERE category = :c
            """),
            {"d": d, "c": category},
        )


def get_rows(conn):
    rows = conn.execute(text("SELECT * FROM mart.social_interactions")).mappings().all()
    return {(r["month"], r["category"]): r for r in rows}


def test_whole_month_is_tracked(db_conn):
    # Only interactions on Jan 2 and Jan 11: the whole of January still counts (31 days)
    load_interactions(db_conn, [(date(2029, 1, 2), "Family"), (date(2029, 1, 11), "Family")])
    row = get_rows(db_conn)[(date(2029, 1, 1), "Family")]

    assert row["window_days"] == 31
    assert float(row["interactions_per_month"]) == pytest.approx(2 / (31 / DAYS_PER_MONTH), abs=0.01)


def test_unused_category_shows_zero(db_conn):
    load_interactions(db_conn, [(date(2029, 1, 2), "Family")])
    rows = get_rows(db_conn)

    for category in ("Friends", "Other"):
        row = rows[(date(2029, 1, 1), category)]
        assert row["window_interactions"] == 0
        assert float(row["interactions_per_month"]) == 0


def test_month_without_interactions_counts_as_zero(db_conn):
    # February has no rows at all, but it lies inside the tracked period
    load_interactions(db_conn, [(date(2029, 1, 5), "Friends"), (date(2029, 3, 5), "Friends")])
    rows = get_rows(db_conn)

    assert (date(2029, 2, 1), "Friends") in rows
    mar = rows[(date(2029, 3, 1), "Friends")]
    assert mar["window_days"] == 31 + 28 + 31
    assert float(mar["interactions_per_month"]) == pytest.approx(2 / (90 / DAYS_PER_MONTH), abs=0.01)


def test_window_drops_months_older_than_12(db_conn):
    # Jan 2028 must be outside the Jan 2029 window (Feb 2028 - Jan 2029)
    load_interactions(db_conn, [(date(2028, 1, 1), "Other")] * 20 + [(date(2029, 1, 1), "Other")])
    row = get_rows(db_conn)[(date(2029, 1, 1), "Other")]

    window_days = (date(2029, 1, 31) - date(2028, 2, 1)).days + 1
    assert row["window_days"] == window_days
    assert row["window_interactions"] == 1


def test_change_is_current_minus_previous_trailing_value(db_conn):
    load_interactions(db_conn, [
        (date(2029, 1, 3), "Family"), (date(2029, 1, 10), "Family"),
        (date(2029, 2, 3), "Family"),
    ])
    rows = get_rows(db_conn)
    jan, feb = rows[(date(2029, 1, 1), "Family")], rows[(date(2029, 2, 1), "Family")]

    assert jan["interactions_change"] is None
    assert float(feb["interactions_change"]) == pytest.approx(
        float(feb["interactions_per_month"]) - float(jan["interactions_per_month"]), abs=0.01
    )
