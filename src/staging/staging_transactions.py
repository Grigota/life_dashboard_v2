import sys
from pathlib import Path

from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine


def get_files_to_process(engine):
    """
    One row per source_file in raw.transactions, with the most recent
    raw file_run_id for that file (the 'current version' to compare against).
    """
    query = text("""
        SELECT source_file, MAX(file_run_id) AS raw_run_id
        FROM raw.transactions
        GROUP BY source_file
    """)
    with engine.connect() as conn:
        return conn.execute(query).fetchall()


def get_last_staged_run_id(engine, filename):
    """
    The raw_run_id (stored in file_hash) of this file's last successful
    STG load, or None if it's never been staged.
    """
    query = text("""
        SELECT file_hash
        FROM ctl.pipeline_runs
        WHERE source_type = 'stg'
          AND source_name = :filename
          AND status = 'success'
        ORDER BY finished_at DESC
        LIMIT 1
    """)
    with engine.connect() as conn:
        result = conn.execute(query, {"filename": filename}).fetchone()
    return result[0] if result else None


def needs_processing(engine, filename, current_raw_run_id):
    last_staged = get_last_staged_run_id(engine, filename)
    return last_staged != str(current_raw_run_id)


def validate_file(engine, source_file):
    """
    Runs 003_validate_transactions.sql. Returns a list of violation
    strings — empty list means the file is clean.
    """
    query = text(Path("sql/stg/003_validate_transactions.sql").read_text())
    with engine.connect() as conn:
        rows = conn.execute(query, {"source_file": source_file}).fetchall()
    return [row.violation for row in rows]


def load_file(engine, source_file, run_id):
    query = text(Path("sql/stg/004_load_transactions.sql").read_text())
    with engine.begin() as conn:
        conn.execute(query, {"source_file": source_file, "file_run_id": run_id})


def process_file(engine, source_file, raw_run_id, force=False):
    if not force and not needs_processing(engine, source_file, raw_run_id):
        return True  # STG already reflects the latest RAW version of this file

    run_id = start_run(engine, source_type="stg", source_name=source_file, file_hash=str(raw_run_id))

    try:
        violations = validate_file(engine, source_file)
        if violations:
            raise ValueError("; ".join(violations))

        load_file(engine, source_file, run_id)
        finish_run_success(engine, run_id)
        print(f"{source_file}: staged")
        return True
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"{source_file}: FAILED — {e}")
        return False


def main():
    engine = get_engine()
    force = "--force" in sys.argv
    failed = []
    for source_file, raw_run_id in get_files_to_process(engine):
        if not process_file(engine, source_file, raw_run_id, force=force):
            failed.append(source_file)

    if failed:
        print(f"transactions staging: {len(failed)} failed ({', '.join(failed)})")
        sys.exit(1)


if __name__ == "__main__":
    main()