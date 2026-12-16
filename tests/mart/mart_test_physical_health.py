"""
SQL-level tests for mart.physical_health.

Each test replaces the physical facts and dwh.dim_physical_metric with a few hand-made
rows (inside a transaction that is rolled back), then checks the view's numbers.
Every metric is the month's own value (no trailing window).
Dates are in 2028-2029 so they can never be confused with real data.
"""
from datetime import date, datetime

import pytest
from sqlalchemy import text

pytestmark = pytest.mark.db

DAYS_PER_MONTH = 365.25 / 12


def setup(conn, periods, steps=(), gym=(), weights=()):
    """
    periods: {metric: (tracked_from, tracked_to)}
    steps:   [(date, steps)]          one row per day
    gym:     [date]                   one row per session
    weights: [(datetime, kg)]         one row per weigh-in
    """
    for table in ("dim_physical_metric", "fact_daily_steps", "fact_gym_sessions", "fact_body_weight"):
        conn.execute(text(f"TRUNCATE dwh.{table}"))
    for metric, (start, end) in periods.items():
        conn.execute(
            text("INSERT INTO dwh.dim_physical_metric (metric, tracked_from, tracked_to) VALUES (:m, :f, :t)"),
            {"m": metric, "f": start, "t": end},
        )
    for d, s in steps:
        conn.execute(text("INSERT INTO dwh.fact_daily_steps (date_key, steps) VALUES (:d, :s)"),
                     {"d": d, "s": s})
    for d in gym:
        conn.execute(text("INSERT INTO dwh.fact_gym_sessions (date_key, duration_minutes) VALUES (:d, 60)"),
                     {"d": d})
    for ts, kg in weights:
        conn.execute(
            text("INSERT INTO dwh.fact_body_weight (date_key, measured_at, weight_kg) VALUES (:d, :ts, :kg)"),
            {"d": ts.date(), "ts": ts, "kg": kg},
        )


def get_rows(conn):
    rows = conn.execute(text("SELECT * FROM mart.physical_health ORDER BY month")).mappings().all()
    return {r["month"]: r for r in rows}


# --- steps ---------------------------------------------------------------------------

def test_steps_skip_days_without_records(db_conn):
    # Jan 2 has no record at all: it is left out, not counted as 0
    setup(db_conn, {"steps": (date(2029, 1, 1), date(2029, 1, 31))},
          steps=[(date(2029, 1, 1), 1000), (date(2029, 1, 3), 3000)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    assert row["steps_days"] == 2
    assert float(row["steps_per_day"]) == 2000


def test_steps_each_month_uses_only_its_own_days(db_conn):
    # January's steps must not leak into February (no trailing window)
    setup(db_conn, {"steps": (date(2029, 1, 1), date(2029, 2, 28))},
          steps=[(date(2029, 1, 1), 50000), (date(2029, 2, 1), 3000)])
    rows = get_rows(db_conn)
    jan, feb = rows[date(2029, 1, 1)], rows[date(2029, 2, 1)]

    assert feb["steps_days"] == 1
    assert float(feb["steps_per_day"]) == 3000
    assert jan["steps_per_day_change"] is None
    assert float(feb["steps_per_day_change"]) == 3000 - 50000


# --- gym -----------------------------------------------------------------------------

def test_gym_month_without_sessions_counts_as_zero(db_conn):
    # Tracking starts Jan 1, first session only in February: January still counts
    setup(db_conn, {"gym": (date(2029, 1, 1), date(2029, 2, 28))},
          gym=[date(2029, 2, 10), date(2029, 2, 20)])
    rows = get_rows(db_conn)
    jan, feb = rows[date(2029, 1, 1)], rows[date(2029, 2, 1)]

    assert jan["gym_tracked_days"] == 31
    assert jan["gym_sessions"] == 0
    assert float(jan["gym_sessions_per_month"]) == 0
    assert feb["gym_tracked_days"] == 28
    assert feb["gym_sessions"] == 2
    assert float(feb["gym_sessions_per_month"]) == pytest.approx(2 / (28 / DAYS_PER_MONTH), abs=0.01)


def test_gym_partial_month_divides_by_tracked_days(db_conn):
    # Export on Jan 16 -> tracked until Jan 15
    setup(db_conn, {"gym": (date(2029, 1, 1), date(2029, 1, 15))}, gym=[date(2029, 1, 5)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    assert row["gym_tracked_days"] == 15
    assert row["gym_sessions"] == 1
    assert float(row["gym_sessions_per_month"]) == pytest.approx(1 / (15 / DAYS_PER_MONTH), abs=0.01)


def test_gym_change_is_this_month_minus_previous_month(db_conn):
    setup(db_conn, {"gym": (date(2029, 1, 1), date(2029, 2, 28))},
          gym=[date(2029, 1, 5), date(2029, 1, 12), date(2029, 2, 10)])
    rows = get_rows(db_conn)
    jan, feb = rows[date(2029, 1, 1)], rows[date(2029, 2, 1)]

    assert jan["gym_sessions_change"] is None
    assert float(feb["gym_sessions_change"]) == pytest.approx(
        float(feb["gym_sessions_per_month"]) - float(jan["gym_sessions_per_month"]), abs=0.01
    )


def test_gym_empty_before_its_period(db_conn):
    # Steps start earlier than gym: gym columns stay empty before its own period
    setup(db_conn,
          {"steps": (date(2028, 12, 1), date(2029, 1, 31)), "gym": (date(2029, 1, 1), date(2029, 1, 31))},
          steps=[(date(2028, 12, 1), 1000)], gym=[date(2029, 1, 5)])
    rows = get_rows(db_conn)

    assert rows[date(2028, 12, 1)]["gym_sessions_per_month"] is None
    assert rows[date(2028, 12, 1)]["gym_sessions"] is None
    assert rows[date(2029, 1, 1)]["gym_tracked_days"] == 31


# --- weight --------------------------------------------------------------------------

def test_weight_averages_each_day_first(db_conn):
    # Jan 1: 70 and 72 (daily avg 71), Jan 2: 74 -> month 72.5, not (70+72+74)/3 = 72
    setup(db_conn, {"weight": (date(2029, 1, 1), date(2029, 1, 31))},
          weights=[(datetime(2029, 1, 1, 7), 70), (datetime(2029, 1, 1, 21), 72),
                   (datetime(2029, 1, 2, 7), 74)])
    row = get_rows(db_conn)[date(2029, 1, 1)]

    assert row["weigh_in_days"] == 2
    assert float(row["weight_kg"]) == pytest.approx(72.5, abs=0.01)


def test_weight_change_is_month_vs_previous_month(db_conn):
    setup(db_conn, {"weight": (date(2029, 1, 1), date(2029, 2, 28))},
          weights=[(datetime(2029, 1, 10, 7), 71), (datetime(2029, 2, 10, 7), 70.4)])
    rows = get_rows(db_conn)

    assert rows[date(2029, 1, 1)]["weight_change"] is None
    assert float(rows[date(2029, 2, 1)]["weight_change"]) == pytest.approx(-0.6, abs=0.01)
