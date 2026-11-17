import glob
import os
import sys
from pathlib import Path

from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine

SQL_DIR = "sql/dwh"
VERIFY_FILE = "011_verify_dwh.sql"


def get_sql_files():
    """
    Every numbered DWH file except the verification query, in numeric order.
    Create-files use IF NOT EXISTS, dimension files upsert, fact loads
    truncate + insert, so the whole sequence is safe to rerun.
    """
    paths = sorted(glob.glob(f"{SQL_DIR}/[0-9][0-9][0-9]_*.sql"))
    return [p for p in paths if os.path.basename(p) != VERIFY_FILE]


def run_sql_file(conn, path):
    conn.execute(text(Path(path).read_text()))


def verify(conn):
    """
    Runs 011_verify_dwh.sql. Returns a list of violation strings --
    empty list means every check passed.
    """
    query = text(Path(f"{SQL_DIR}/{VERIFY_FILE}").read_text())
    rows = conn.execute(query).fetchall()
    return [f"{row.check_name}: {row.detail}" for row in rows]


def main():
    engine = get_engine()
    run_id = start_run(engine, source_type="dwh", source_name="full_refresh")
    current_file = None

    try:
        # One transaction: if any file or any check fails, everything rolls back
        # and the previous DWH contents stay untouched.
        with engine.begin() as conn:
            for path in get_sql_files():
                current_file = os.path.basename(path)
                run_sql_file(conn, path)

            current_file = VERIFY_FILE
            violations = verify(conn)
            if violations:
                raise ValueError("; ".join(violations))

        finish_run_success(engine, run_id)
        print("dwh: loaded")
    except Exception as e:
        # Keep the stored message short: the database's own error text plus the file that failed.
        reason = str(getattr(e, "orig", e)).strip()
        message = f"{current_file}: {reason}" if current_file else reason
        finish_run_failure(engine, run_id, message)
        print(f"dwh: FAILED — {message}")
        sys.exit(1)


if __name__ == "__main__":
    main()
