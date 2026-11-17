import sys
from pathlib import Path

from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine

# The whole export is one source, so STG is refreshed as one unit.
SOURCE_NAME = "export.xml"


def get_raw_run_id(engine):
    """The file_run_id of the export currently in RAW, or None if RAW is empty."""
    query = text("SELECT MAX(file_run_id) FROM raw.health_export")
    with engine.connect() as conn:
        return conn.execute(query).scalar()


def get_last_staged_run_id(engine):
    """
    The raw_run_id (stored in file_hash) of the last successful STG load,
    or None if the export has never been staged.
    """
    query = text("""
        SELECT file_hash
        FROM ctl.pipeline_runs
        WHERE source_type = 'stg'
          AND source_name = :source_name
          AND status = 'success'
        ORDER BY finished_at DESC
        LIMIT 1
    """)
    with engine.connect() as conn:
        result = conn.execute(query, {"source_name": SOURCE_NAME}).fetchone()
    return result[0] if result else None


def needs_processing(engine, current_raw_run_id):
    last_staged = get_last_staged_run_id(engine)
    return last_staged != str(current_raw_run_id)


def validate(engine):
    """
    Runs 022_validate_health.sql. Returns a list of violation strings --
    empty list means the export is clean.
    """
    query = text(Path("sql/stg/022_validate_health.sql").read_text())
    with engine.connect() as conn:
        rows = conn.execute(query).fetchall()
    return [row.violation for row in rows]


def load(engine, run_id):
    query = text(Path("sql/stg/023_load_health.sql").read_text())
    with engine.begin() as conn:
        conn.execute(query, {"file_run_id": run_id})


def main():
    engine = get_engine()
    force = "--force" in sys.argv

    raw_run_id = get_raw_run_id(engine)
    if raw_run_id is None:
        print("health: RAW is empty, nothing to stage")
        return
    if not force and not needs_processing(engine, raw_run_id):
        return  # STG already reflects the export in RAW

    run_id = start_run(engine, source_type="stg", source_name=SOURCE_NAME, file_hash=str(raw_run_id))

    try:
        violations = validate(engine)
        if violations:
            raise ValueError("; ".join(violations))

        load(engine, run_id)
        finish_run_success(engine, run_id)
        print("health: staged")
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"health: FAILED — {e}")
        sys.exit(1)


if __name__ == "__main__":
    main()
