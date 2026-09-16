import os
import hashlib
from datetime import datetime
import pandas as pd
from sqlalchemy import text
from src.db import get_engine

TRANSACTIONS_DIR = "data/finance/transactions"

def get_file_hash(filepath):
    """Hash the file's contents so we can detect corrected versions of a file with the same name."""
    with open(filepath, "rb") as f:
        contents = f.read()
    return hashlib.sha256(contents).hexdigest()


def get_last_successful_hash(engine, filename):
    """
    Return the file_hash of the most recent successful load for this filename,
    or None if it has never been successfully loaded.
    """
    query = text("""
        SELECT file_hash
        FROM ctl.pipeline_runs
        WHERE source_type = 'file'
          AND source_name = :filename
          AND status = 'success'
        ORDER BY finished_at DESC
        LIMIT 1
    """)
    with engine.connect() as conn:
        result = conn.execute(query, {"filename": filename}).fetchone()
    return result[0] if result else None


def needs_processing(engine, filename, current_hash):
    """
    A file needs processing if it has never succeeded before, or if its
    current content hash differs from the last successful load (i.e. it
    was corrected since).
    """
    last_hash = get_last_successful_hash(engine, filename)
    return last_hash != current_hash


def start_run(engine, filename, file_hash):
    """
    Insert a new 'running' row into ctl.pipeline_runs and return its run_id,
    so later steps can update it on success/failure.
    """
    query = text("""
        INSERT INTO ctl.pipeline_runs
            (source_type, source_name, file_hash, status, started_at)
        VALUES
            ('file', :filename, :file_hash, 'running', :started_at)
        RETURNING run_id
    """)
    with engine.begin() as conn:
        result = conn.execute(query, {
            "filename": filename,
            "file_hash": file_hash,
            "started_at": datetime.now()
        })
        return result.fetchone()[0]


def finish_run_success(engine, run_id):
    query = text("""
        UPDATE ctl.pipeline_runs
        SET status = 'success', finished_at = :finished_at
        WHERE run_id = :run_id
    """)
    with engine.begin() as conn:
        conn.execute(query, {"run_id": run_id, "finished_at": datetime.now()})


def finish_run_failure(engine, run_id, error_message):
    query = text("""
        UPDATE ctl.pipeline_runs
        SET status = 'failed', finished_at = :finished_at, error_message = :error_message
        WHERE run_id = :run_id
    """)
    with engine.begin() as conn:
        conn.execute(query, {
            "run_id": run_id,
            "finished_at": datetime.now(),
            "error_message": str(error_message)
        })


REQUIRED_COLUMNS = {"day", "amount", "category"}

def read_and_validate(filepath):
    """
    Read a transactions CSV and confirm the required columns exist.
    Everything else (ranges, types, business rules) is STG's job, not RAW's.
    """
    try:
        df = pd.read_csv(filepath)
    except Exception as e:
        raise ValueError(f"Failed to parse CSV: {e}")

    df.columns = df.columns.str.strip().str.lower()

    missing_columns = REQUIRED_COLUMNS - set(df.columns)
    if missing_columns:
        raise ValueError(f"Missing required columns: {missing_columns}")

    return df


def load_to_raw(engine, df, filename, run_id):
    """
    Replace any existing raw.transactions rows for this source_file with
    the new set, and stamp them with this run's metadata. RAW keeps only
    the latest accepted version per file (history lives in ctl.pipeline_runs).
    """
    df = df.copy()
    df["source_file"] = filename
    df["loaded_at"] = datetime.now()
    df["file_run_id"] = run_id

    with engine.begin() as conn:
        conn.execute(
            text("DELETE FROM raw.transactions WHERE source_file = :filename"),
            {"filename": filename}
        )
        df.to_sql("transactions", conn, schema="raw", if_exists="append", index=False)


def process_file(engine, filepath):
    filename = os.path.basename(filepath)
    file_hash = get_file_hash(filepath)

    if not needs_processing(engine, filename, file_hash):
        return  # already loaded this exact version, nothing to do

    run_id = start_run(engine, filename, file_hash)

    try:
        df = read_and_validate(filepath)
        load_to_raw(engine, df, filename, run_id)
        finish_run_success(engine, run_id)
        print(f"{filename}: loaded ({len(df)} rows)")
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"{filename}: FAILED — {e}")


def main():
    engine = get_engine()
    for fname in sorted(os.listdir(TRANSACTIONS_DIR)):
        if fname.endswith(".csv"):
            process_file(engine, os.path.join(TRANSACTIONS_DIR, fname))


if __name__ == "__main__":
    main()