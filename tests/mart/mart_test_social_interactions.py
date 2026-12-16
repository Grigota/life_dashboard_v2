"""
SQL-level tests for mart.social_interactions.

Each test replaces dwh.fact_social_interactions with a few hand-made interactions (inside a
transaction that is rolled back), then checks the view's numbers.
Every metric is the month's own count (no trailing window).
Dates are in 2029 so they can never be confused with real data.
"""
from datetime import date

import pytest
from sqlalchemy import text

pytestmark = pytest.mark.db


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


def test_month_counts_its_interactions(db_conn):
    load_interactions(db_conn, [(date(2029, 1, 2), "Family"), (date(2029, 1, 11), "Family")])
    row = get_rows(db_conn)[(date(2029, 1, 1), "Family")]

    assert row["interactions"] == 2
    assert row["interactions_change"] is None  # first month, nothing to compare with


def test_unused_category_shows_zero(db_conn):
    load_interactions(db_conn, [(date(2029, 1, 2), "Family")])
    rows = get_rows(db_conn)

    for category in ("Friends", "Other"):
        assert rows[(date(2029, 1, 1), category)]["interactions"] == 0


def test_month_without_interactions_counts_as_zero(db_conn):
    # February has no rows at all, but it lies inside the tracked period
    load_interactions(db_conn, [(date(2029, 1, 5), "Friends"), (date(2029, 3, 5), "Friends")])
    rows = get_rows(db_conn)

    feb = rows[(date(2029, 2, 1), "Friends")]
    mar = rows[(date(2029, 3, 1), "Friends")]
    assert feb["interactions"] == 0
    assert feb["interactions_change"] == -1
    assert mar["interactions"] == 1
    assert mar["interactions_change"] == 1


def test_each_month_uses_only_its_own_interactions(db_conn):
    # Twenty interactions in January must not leak into February (no trailing window)
    load_interactions(db_conn, [(date(2029, 1, 1), "Other")] * 20 + [(date(2029, 2, 1), "Other")])
    rows = get_rows(db_conn)

    feb = rows[(date(2029, 2, 1), "Other")]
    assert feb["interactions"] == 1
    assert feb["interactions_change"] == -19


def test_change_is_this_month_minus_previous_month(db_conn):
    load_interactions(db_conn, [
        (date(2029, 1, 3), "Family"), (date(2029, 1, 10), "Family"),
        (date(2029, 2, 3), "Family"),
    ])
    rows = get_rows(db_conn)
    jan, feb = rows[(date(2029, 1, 1), "Family")], rows[(date(2029, 2, 1), "Family")]

    assert jan["interactions_change"] is None
    assert feb["interactions_change"] == feb["interactions"] - jan["interactions"]
    assert feb["interactions_change"] == -1
