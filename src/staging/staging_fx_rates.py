import sys
from pathlib import Path

from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine


def get_dates_to_process(engine):
    """
    One row per distinct date in raw.fx_rates, with the most recent
    raw api_run_id for that date (the 'current version' to compare against).
    """
    query = text("""
        SELECT date, MAX(api_run_id) AS raw_run_id
        FROM raw.fx_rates
        GROUP BY date
    """)
    with engine.connect() as conn:
        return conn.execute(query).fetchall()


def get_last_staged_run_id(engine, rate_date):
    """
    The raw_run_id (stored in file_hash) of this date's last successful
    STG load, or None if it's never been staged.
    """
    query = text("""
        SELECT file_hash
        FROM ctl.pipeline_runs
        WHERE source_type = 'stg'
          AND source_name = :rate_date
          AND status = 'success'
        ORDER BY finished_at DESC
        LIMIT 1
    """)
    with engine.connect() as conn:
        result = conn.execute(query, {"rate_date": str(rate_date)}).fetchone()
    return result[0] if result else None


def needs_processing(engine, rate_date, current_raw_run_id):
    last_staged = get_last_staged_run_id(engine, rate_date)
    return last_staged != str(current_raw_run_id)


def validate_date(engine, rate_date):
    """
    Runs 008_validate_fx_rates.sql. Returns a list of violation
    strings — empty list means the date's rates are clean.
    """
    query = text(Path("sql/stg/008_validate_fx_rates.sql").read_text())
    with engine.connect() as conn:
        rows = conn.execute(query, {"rate_date": rate_date}).fetchall()
    return [row.violation for row in rows]


def load_date(engine, rate_date, run_id):
    query = text(Path("sql/stg/009_load_fx_rates.sql").read_text())
    with engine.begin() as conn:
        conn.execute(query, {"rate_date": rate_date})


def process_date(engine, rate_date, raw_run_id, force=False):
    """Returns False only if this date failed. Skipped or staged = True."""
    if not force and not needs_processing(engine, rate_date, raw_run_id):
        return True  # STG already reflects the latest RAW version of this date

    run_id = start_run(engine, source_type="stg", source_name=str(rate_date), file_hash=str(raw_run_id))

    try:
        violations = validate_date(engine, rate_date)
        if violations:
            raise ValueError("; ".join(violations))

        load_date(engine, rate_date, run_id)
        finish_run_success(engine, run_id)
        print(f"{rate_date}: staged")
        return True
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"{rate_date}: FAILED — {e}")
        return False


def main():
    engine = get_engine()
    force = "--force" in sys.argv
    failed = []
    for rate_date, raw_run_id in get_dates_to_process(engine):
        if not process_date(engine, rate_date, raw_run_id, force=force):
            failed.append(rate_date)

    if failed:
        print(f"fx staging: {len(failed)} failed ({', '.join(str(d) for d in failed)})")
        sys.exit(1)


if __name__ == "__main__":
    main()