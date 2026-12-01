"""
Exports every view in the mart schema to a CSV file for Tableau Public,
which can't connect to PostgreSQL directly.

One file per view, named after it (mart.finance_savings_rate ->
tableau_exports/finance_savings_rate.csv). The public views (mart.public_*) go to
tableau_exports/public/: the public workbook connects only to that folder, so private
data can't end up in it by mistake. Files are overwritten on every run,
so in Tableau "Refresh" on the data source picks up the new month.
tableau_exports/ holds personal data and is in .gitignore.

Run from the repo root, after the pipeline:
  python3 -m scripts.export_tableau
"""
import sys
from pathlib import Path

import pandas as pd
from sqlalchemy import text

from src.db import get_engine

EXPORT_DIR = Path("tableau_exports")
PUBLIC_DIR = EXPORT_DIR / "public"

# Every view in mart, so a new mart view is exported without editing this file.
LIST_VIEWS = text("""
    SELECT table_name
    FROM information_schema.views
    WHERE table_schema = 'mart'
    ORDER BY table_name
""")


def main():
    engine = get_engine()
    PUBLIC_DIR.mkdir(parents=True, exist_ok=True)
    try:
        with engine.connect() as conn:
            views = conn.execute(LIST_VIEWS).scalars().all()
            if not views:
                raise RuntimeError("no views in schema mart (run scripts.init_db first)")
            total_rows = 0
            for view in views:
                df = pd.read_sql_query(text(f'SELECT * FROM mart."{view}"'), conn)
                folder = PUBLIC_DIR if view.startswith("public_") else EXPORT_DIR
                df.to_csv(folder / f"{view}.csv", index=False)
                total_rows += len(df)
    except Exception as e:
        reason = str(getattr(e, "orig", e)).strip()
        print(f"export_tableau: FAILED — {reason}")
        sys.exit(1)

    print(f"export_tableau: {len(views)} views, {total_rows} rows -> {EXPORT_DIR}/")


if __name__ == "__main__":
    main()
