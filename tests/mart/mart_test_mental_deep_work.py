"""
SQL-level tests for mart.mental_deep_work.

Each test replaces dwh.fact_deep_work with a few hand-made sessions (inside a
transaction that is rolled back), then checks the view's numbers.
Dates are in 2028-2029 so they can never be confused with real data.
"""
from datetime import date

import pytest
from sqlalchemy import text

pytestmark = pytest.mark.db


def load_sessions(conn, sessions):
    """sessions: list of (date, minutes). All use category DE."""
    conn.execute(text("TRUNCATE dwh.fact_deep_work"))
    for d, minutes in sessions:
        conn.execute(
            text("""
                INSERT INTO dwh.fact_deep_work (date_key, mental_category_id, minutes)
                SELECT :d, mental_category_id, :m
                FROM dwh.dim_mental_category WHERE category = 'DE'
            """),
            {"d": d, "m": minutes},
        )


def get_rows(conn):
    rows = conn.execute(text("SELECT * FROM mart.mental_deep_work ORDER BY month")).mappings().all()
    return {r["month"]: r for r in rows}


def test_zero_days_count_in_the_average(db_conn):
    # Jan 1 and Jan 3 studied, the other 29 days of January are zero days
    load_sessions(db_conn, [(date(2029, 1, 1), 60), (date(2029, 1, 3), 60)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    assert row["window_days"] == 31
    assert float(row["deep_work_hours_per_week"]) == pytest.approx(2 / (31 / 7), abs=0.01)
    assert float(row["active_days_per_week"]) == pytest.approx(2 / (31 / 7), abs=0.01)
    assert float(row["hours_per_active_day"]) == pytest.approx(1.0, abs=0.01)


def test_several_sessions_on_one_day_are_one_active_day(db_conn):
    load_sessions(db_conn, [(date(2029, 1, 1), 30), (date(2029, 1, 1), 30), (date(2029, 1, 1), 60)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    assert row["window_days"] == 31
    assert float(row["active_days_per_week"]) == pytest.approx(1 / (31 / 7), abs=0.01)
    assert float(row["hours_per_active_day"]) == pytest.approx(2.0, abs=0.01)


def test_tracked_period_ends_at_month_end(db_conn):
    # Last session on Jan 10: Jan 11-31 still count, as zero days
    load_sessions(db_conn, [(date(2029, 1, 1), 60), (date(2029, 1, 10), 60)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    assert row["window_days"] == 31


def test_window_drops_months_older_than_12(db_conn):
    # A big session in Jan 2028 must be outside the Jan 2029 window (Feb 2028 - Jan 2029)
    load_sessions(db_conn, [(date(2028, 1, 1), 6000), (date(2029, 1, 1), 60)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    window_days = (date(2029, 1, 31) - date(2028, 2, 1)).days + 1
    assert row["window_days"] == window_days
    assert float(row["deep_work_hours_per_week"]) == pytest.approx(1 / (window_days / 7), abs=0.01)
    assert float(row["hours_per_active_day"]) == pytest.approx(1.0, abs=0.01)


def test_change_is_current_minus_previous_trailing_value(db_conn):
    load_sessions(db_conn, [
        (date(2029, 1, 1), 120), (date(2029, 1, 31), 120),
        (date(2029, 2, 1), 60), (date(2029, 2, 28), 60),
    ])
    rows = get_rows(db_conn)
    jan, feb = rows[date(2029, 1, 1)], rows[date(2029, 2, 1)]

    assert jan["deep_work_change"] is None
    assert float(feb["deep_work_change"]) == pytest.approx(
        float(feb["deep_work_hours_per_week"]) - float(jan["deep_work_hours_per_week"]), abs=0.01
    )
    assert float(feb["hours_per_active_day_change"]) == pytest.approx(
        float(feb["hours_per_active_day"]) - float(jan["hours_per_active_day"]), abs=0.01
    )
