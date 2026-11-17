from datetime import datetime

from sqlalchemy import text


def start_run(engine, source_type, source_name, file_hash=None):
    """
    Insert a new 'running' row into ctl.pipeline_runs and return its run_id.
    source_type is 'file' or 'api'; file_hash only applies to files.
    """
    query = text("""
        INSERT INTO ctl.pipeline_runs
            (source_type, source_name, file_hash, status, started_at)
        VALUES
            (:source_type, :source_name, :file_hash, 'running', :started_at)
        RETURNING run_id
    """)
    with engine.begin() as conn:
        result = conn.execute(query, {
            "source_type": source_type,
            "source_name": source_name,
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
            "error_message": str(getattr(error_message, "orig", error_message)).strip()
        })