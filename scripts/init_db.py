"""
Builds the whole database structure from the repo: schemas, ctl, raw, stg,
foreign keys, dwh tables and mart views. Every file is safe to rerun
(IF NOT EXISTS, CREATE OR REPLACE, drop-then-add FKs, upsert lookups),
so this script can run any number of times on a new or an existing database.

Run from the repo root:  python3 -m scripts.init_db
"""
import glob
import sys
from pathlib import Path

from sqlalchemy import text

from src.db import get_engine

ROOT = Path(__file__).resolve().parent.parent

# Fixed order. File numbers alone are not enough: ctl must exist before raw
# (raw FKs point to ctl.pipeline_runs), and 004 alters stg tables, so it runs
# after them. Validate/load files are not here: the pipeline scripts run them.
INIT_FILES = [
    # 1. Schemas
    "sql/000_create_schemas.sql",
    # 2. Control table (raw and stg FKs reference it)
    "sql/002_init_ctl.sql",
    # 3. RAW tables
    "sql/001_init_raw.sql",
    "sql/005_init_raw_mental.sql",
    "sql/006_init_raw_social.sql",
    "sql/007_init_raw_health.sql",
    # 4. STG tables and lookups (with seed rows)
    "sql/stg/001_create_transactions_category_lookup.sql",
    "sql/stg/002_create_transactions.sql",
    "sql/stg/005_create_fx_rates.sql",
    "sql/stg/006_create_snapshot_category_lookup.sql",
    "sql/stg/007_create_snapshots.sql",
    "sql/stg/012_create_mental_category_lookup.sql",
    "sql/stg/013_create_mental.sql",
    "sql/stg/016_create_social_category_lookup.sql",
    "sql/stg/017_create_social.sql",
    "sql/stg/020_create_health_source_lookup.sql",
    "sql/stg/021_create_health.sql",
    # 5. FKs to ctl that are not inside a CREATE TABLE (needs raw and stg tables)
    "sql/004_add_ctl_foreign_keys.sql",
    # 6. DWH tables (mart views read them; dwh_load.py reruns these harmlessly)
    "sql/dwh/001_create_dim_date.sql",
    "sql/dwh/002_create_dim_currency.sql",
    "sql/dwh/003_create_dim_transaction_category.sql",
    "sql/dwh/004_create_dim_capital_category.sql",
    "sql/dwh/005_create_fact_transactions.sql",
    "sql/dwh/007_create_fact_fx_rates.sql",
    "sql/dwh/009_create_fact_snapshots.sql",
    "sql/dwh/012_create_dim_mental_category.sql",
    "sql/dwh/013_create_fact_deep_work.sql",
    "sql/dwh/015_create_dim_social_category.sql",
    "sql/dwh/016_create_fact_social_interactions.sql",
    "sql/dwh/018_create_dim_physical_metric.sql",
    "sql/dwh/019_create_fact_daily_steps.sql",
    "sql/dwh/021_create_fact_body_weight.sql",
    "sql/dwh/023_create_fact_gym_sessions.sql",
    # 7. Mart views (numeric order = dependency order: 003 reads 002, 004 reads 003, ...)
    "sql/mart/001_create_finance_snapshots_rub.sql",
    "sql/mart/002_create_finance_fx_monthly.sql",
    "sql/mart/003_create_finance_monthly_cashflow.sql",
    "sql/mart/004_create_finance_savings_rate.sql",
    "sql/mart/005_create_finance_capital_growth.sql",
    "sql/mart/006_create_finance_capital_allocation.sql",
    "sql/mart/007_create_finance_transactions_by_category.sql",
    "sql/mart/008_create_mental_deep_work.sql",
    "sql/mart/009_create_social_interactions.sql",
    "sql/mart/010_create_physical_health.sql",
    # 8. Public views (read the views above; the only data the public dashboard uses)
    "sql/mart/011_create_public_kpis.sql",
    "sql/mart/012_create_public_capital_allocation.sql",
]

# Every structure file in the repo must be in INIT_FILES, so a new file
# can't be forgotten (the rebuilt database would silently miss it).
STRUCTURE_PATTERNS = [
    "sql/[0-9][0-9][0-9]_*.sql",
    "sql/stg/[0-9][0-9][0-9]_create_*.sql",
    "sql/dwh/[0-9][0-9][0-9]_create_*.sql",
    "sql/mart/[0-9][0-9][0-9]_*.sql",
]


def check_file_list():
    """Returns a list of problems: listed files that are missing, repo files not listed."""
    listed = set(INIT_FILES)
    in_repo = {
        str(Path(p).relative_to(ROOT))
        for pattern in STRUCTURE_PATTERNS
        for p in glob.glob(str(ROOT / pattern))
    }
    problems = [f"missing file: {f}" for f in INIT_FILES if f not in in_repo]
    problems += [f"not in INIT_FILES: {f}" for f in sorted(in_repo - listed)]
    return problems


def main():
    problems = check_file_list()
    if problems:
        print("init_db: FAILED — " + "; ".join(problems))
        sys.exit(1)

    engine = get_engine()
    current_file = None
    try:
        # One transaction: if any file fails, nothing is changed.
        with engine.begin() as conn:
            for current_file in INIT_FILES:
                conn.execute(text((ROOT / current_file).read_text()))
    except Exception as e:
        reason = str(getattr(e, "orig", e)).strip()
        # current_file is None when the connection itself failed, before any file ran.
        where = f"{current_file}: " if current_file else ""
        print(f"init_db: FAILED — {where}{reason}")
        sys.exit(1)

    print(f"init_db: {len(INIT_FILES)} files applied to '{engine.url.database}'")


if __name__ == "__main__":
    main()
