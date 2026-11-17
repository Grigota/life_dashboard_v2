import hashlib
import os
import sys
from datetime import datetime

import pandas as pd
from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine

# Only .csv files directly in this folder are loaded.
# Subfolders (e.g. data/social/archive/) are skipped on purpose.
SOCIAL_DIR = "data/social"
REQUIRED_COLUMNS = {"day", "category"}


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
    current content hash differs from the last successful load.
    """
    last_hash = get_last_successful_hash(engine, filename)
    return last_hash != current_hash


def read_and_validate(filepath):
    """
    Read a social CSV and confirm the required columns exist.
    Everything else (day range, categories) is STG's job, not RAW's.
    """
    try:
        df = pd.read_csv(filepath)
    except Exception as e:
        raise ValueError(f"Failed to parse CSV: {e}")

    df.columns = df.columns.str.strip().str.lower()

    missing_columns = REQUIRED_COLUMNS - set(df.columns)
    if missing_columns:
        raise ValueError(f"Missing required columns: {missing_columns}")

    return df[sorted(REQUIRED_COLUMNS)]


def load_to_raw(engine, df, filename, run_id):
    """
    Replace any existing raw.social rows for this source_file with the new set.
    RAW keeps only the latest accepted version per file (history lives in ctl.pipeline_runs).
    """
    df = df.copy()
    df["source_file"] = filename
    df["loaded_at"] = datetime.now()
    df["file_run_id"] = run_id

    with engine.begin() as conn:
        conn.execute(
            text("DELETE FROM raw.social WHERE source_file = :filename"),
            {"filename": filename}
        )
        df.to_sql("social", conn, schema="raw", if_exists="append", index=False)


def process_file(engine, filepath, force=False):
    """Returns 'loaded', 'skipped' or 'failed'."""
    filename = os.path.basename(filepath)
    file_hash = get_file_hash(filepath)

    if not force and not needs_processing(engine, filename, file_hash):
        return "skipped"  # already loaded this exact version, nothing to do

    run_id = start_run(engine, source_type="file", source_name=filename, file_hash=file_hash)

    try:
        df = read_and_validate(filepath)
        load_to_raw(engine, df, filename, run_id)
        finish_run_success(engine, run_id)
        print(f"{filename}: loaded ({len(df)} rows)")
        return "loaded"
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"{filename}: FAILED — {e}")
        return "failed"


def main():
    engine = get_engine()
    force = "--force" in sys.argv

    csv_files = sorted(
        f for f in os.listdir(SOCIAL_DIR)
        if f.endswith(".csv") and os.path.isfile(os.path.join(SOCIAL_DIR, f))
    )
    if not csv_files:
        # The folder always has data, so an empty folder means a wrong
        # path or Docker mount: fail loudly instead of a silent green run.
        print(f"social ingestion: no CSV files found in {SOCIAL_DIR}")
        sys.exit(1)

    results = {"loaded": [], "skipped": [], "failed": []}
    for fname in csv_files:
        status = process_file(engine, os.path.join(SOCIAL_DIR, fname), force=force)
        results[status].append(fname)

    # One summary line, always printed, even when nothing was loaded.
    print(
        f"social ingestion: {len(csv_files)} files found, "
        f"{len(results['loaded'])} loaded, "
        f"{len(results['skipped'])} skipped, "
        f"{len(results['failed'])} failed"
    )

    if results["failed"]:
        print(f"social ingestion: failed files: {', '.join(results['failed'])}")
        sys.exit(1)


if __name__ == "__main__":
    main()
