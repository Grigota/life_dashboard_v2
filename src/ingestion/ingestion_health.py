import hashlib
import os
import sys
import xml.etree.ElementTree as ET
from datetime import datetime

import pandas as pd
from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine

# Unzipped Apple Health export. It holds the whole history every time.
EXPORT_PATH = "data/physical/apple_health_export/export.xml"

# Record types we keep. Everything else in the export (heart rate, sleep, ...) is skipped.
RECORD_TYPES = {
    "HKQuantityTypeIdentifierStepCount",
    "HKQuantityTypeIdentifierBodyMass",
}

RECORD_COLUMNS = ["record_type", "source_name", "unit", "value",
                  "start_date", "end_date", "creation_date"]
WORKOUT_COLUMNS = ["activity_type", "source_name", "duration", "duration_unit",
                   "start_date", "end_date", "creation_date"]


def get_file_hash(filepath):
    """Hash in 1 MB chunks: the export can be hundreds of MB."""
    h = hashlib.sha256()
    with open(filepath, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def get_last_successful_hash(engine, filename):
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
    last_hash = get_last_successful_hash(engine, filename)
    return last_hash != current_hash


def to_number(value, what):
    if value is None:
        return None
    try:
        return float(value)
    except ValueError:
        raise ValueError(f"non-numeric {what}: {value}")


def parse_export(filepath):
    """
    Stream through export.xml one element at a time (the file is too big to load whole)
    and keep the export date, the records of RECORD_TYPES and all workouts.
    Values are kept as written; choosing sources and dates is STG's job.
    """
    export_date = None
    records, workouts = [], []

    try:
        for _, elem in ET.iterparse(filepath, events=("end",)):
            if elem.tag == "ExportDate":
                export_date = elem.get("value")
            elif elem.tag == "Record":
                if elem.get("type") in RECORD_TYPES:
                    records.append({
                        "record_type": elem.get("type"),
                        "source_name": elem.get("sourceName"),
                        "unit": elem.get("unit"),
                        "value": to_number(elem.get("value"), "record value"),
                        "start_date": elem.get("startDate"),
                        "end_date": elem.get("endDate"),
                        "creation_date": elem.get("creationDate"),
                    })
                elem.clear()  # free memory as we go
            elif elem.tag == "Workout":
                workouts.append({
                    "activity_type": elem.get("workoutActivityType"),
                    "source_name": elem.get("sourceName"),
                    "duration": to_number(elem.get("duration"), "workout duration"),
                    "duration_unit": elem.get("durationUnit"),
                    "start_date": elem.get("startDate"),
                    "end_date": elem.get("endDate"),
                    "creation_date": elem.get("creationDate"),
                })
                elem.clear()
    except ET.ParseError as e:
        raise ValueError(f"Failed to parse XML: {e}")

    if export_date is None:
        raise ValueError("ExportDate not found in the export")
    if not records:
        raise ValueError("No step or body mass records found in the export")

    return (
        export_date,
        pd.DataFrame(records, columns=RECORD_COLUMNS),
        pd.DataFrame(workouts, columns=WORKOUT_COLUMNS),
    )


def load_to_raw(engine, export_date, records, workouts, filename, run_id):
    """
    Full replace: the export contains the whole history, so all previous RAW health rows
    are deleted and the new set is inserted, in one transaction.
    """
    loaded_at = datetime.now()
    meta = {"source_file": filename, "loaded_at": loaded_at, "file_run_id": run_id}
    records = records.assign(**meta)
    workouts = workouts.assign(**meta)

    with engine.begin() as conn:
        conn.execute(text("DELETE FROM raw.health_records"))
        conn.execute(text("DELETE FROM raw.health_workouts"))
        conn.execute(text("DELETE FROM raw.health_export"))
        conn.execute(
            text("""
                INSERT INTO raw.health_export (export_date, source_file, loaded_at, file_run_id)
                VALUES (:export_date, :source_file, :loaded_at, :file_run_id)
            """),
            {"export_date": export_date, **meta},
        )
        records.to_sql("health_records", conn, schema="raw", if_exists="append",
                       index=False, method="multi", chunksize=5000)
        workouts.to_sql("health_workouts", conn, schema="raw", if_exists="append",
                        index=False, method="multi", chunksize=5000)


def process_file(engine, filepath, force=False):
    """Returns 'loaded', 'skipped' or 'failed'."""
    filename = os.path.basename(filepath)
    file_hash = get_file_hash(filepath)

    if not force and not needs_processing(engine, filename, file_hash):
        return "skipped"  # already loaded this exact export, nothing to do

    run_id = start_run(engine, source_type="file", source_name=filename, file_hash=file_hash)

    try:
        export_date, records, workouts = parse_export(filepath)
        load_to_raw(engine, export_date, records, workouts, filename, run_id)
        finish_run_success(engine, run_id)
        print(f"{filename}: loaded ({len(records)} records, {len(workouts)} workouts, "
              f"exported {export_date})")
        return "loaded"
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"{filename}: FAILED — {e}")
        return "failed"


def main():
    engine = get_engine()
    force = "--force" in sys.argv
    if not os.path.isfile(EXPORT_PATH):
        # The export always exists, so a missing file means a wrong path or
        # Docker mount: fail (exit 1) instead of a silent green run.
        print(f"health ingestion: no export found at {EXPORT_PATH}")
        sys.exit(1)

    status = process_file(engine, EXPORT_PATH, force=force)

    # One summary line, always printed, even when nothing was loaded.
    print(f"health ingestion: {os.path.basename(EXPORT_PATH)} {status}")

    if status == "failed":
        sys.exit(1)


if __name__ == "__main__":
    main()
