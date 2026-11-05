"""
Compares two databases built from this repo, to prove that a database rebuilt
from the repo (init_db + pipeline) matches the real one:
  - structure: columns, constraints, indexes, view definitions
  - data: every mart view and every STG lookup table

Surrogate key columns (*_id) are skipped in the data check: two correct databases
can give the same category a different id. Everything else must match exactly.

Run from the repo root:
  python3 -m scripts.compare_dbs life_dashboard_clean              # same server
  python3 -m scripts.compare_dbs life_dashboard --port 5433        # Docker database
(the first database is the one in .env; the second is the argument, on the same
host and port unless --port is given)
"""
import argparse
import sys

import pandas as pd
from sqlalchemy import create_engine, text

from src.db import get_engine

SCHEMAS = ["raw", "stg", "dwh", "mart", "ctl"]
MAX_SHOWN = 5  # differences printed per check

STRUCTURE_QUERIES = {
    "columns": """
        SELECT table_schema || '.' || table_name AS object,
               ordinal_position || ' ' || column_name || ' ' || data_type
               || ' nullable=' || is_nullable
               || ' default=' || COALESCE(column_default, '-') AS detail
        FROM information_schema.columns
        WHERE table_schema::text = ANY(:schemas)
    """,
    "constraints": """
        SELECT c.conrelid::regclass::text AS object,
               c.conname || ': ' || pg_get_constraintdef(c.oid) AS detail
        FROM pg_constraint c
        JOIN pg_namespace n ON n.oid = c.connamespace
        WHERE n.nspname::text = ANY(:schemas)
    """,
    "indexes": """
        SELECT schemaname || '.' || tablename AS object, indexdef AS detail
        FROM pg_indexes
        WHERE schemaname::text = ANY(:schemas)
    """,
    "views": """
        SELECT schemaname || '.' || viewname AS object, definition AS detail
        FROM pg_views
        WHERE schemaname::text = ANY(:schemas)
    """,
}

DATA_OBJECTS_QUERY = """
    SELECT table_schema || '.' || table_name
    FROM information_schema.tables
    WHERE table_schema = 'mart'
       OR (table_schema = 'stg' AND right(table_name, 7) = '_lookup')
    ORDER BY 1
"""


def structure(engine, query):
    with engine.connect() as conn:
        rows = conn.execute(text(query), {"schemas": SCHEMAS}).fetchall()
    return {(r.object, r.detail) for r in rows}


def show(label, items):
    items = sorted(items)
    for item in items[:MAX_SHOWN]:
        print(f"      only in {label}: {item}")
    if len(items) > MAX_SHOWN:
        print(f"      ... and {len(items) - MAX_SHOWN} more")


def compare_structure(a, b, name_a, name_b):
    """Returns True if every structure check matches."""
    ok = True
    print("structure:")
    for check, query in STRUCTURE_QUERIES.items():
        sa, sb = structure(a, query), structure(b, query)
        if sa == sb:
            print(f"  {check}: identical ({len(sa)})")
        else:
            ok = False
            print(f"  {check}: DIFFERENT")
            show(name_a, sa - sb)
            show(name_b, sb - sa)
    return ok


def read_object(engine, name):
    """All rows as text, without *_id columns, in a fixed order."""
    df = pd.read_sql(text(f"SELECT * FROM {name}"), engine)
    df = df.drop(columns=[c for c in df.columns if c.endswith("_id")])
    df = df.astype(str)
    return df.sort_values(list(df.columns)).reset_index(drop=True)


def compare_data(a, b, name_a, name_b):
    """Returns True if every mart and lookup has exactly the same rows."""
    ok = True
    print("data (*_id columns skipped):")
    with a.connect() as conn:
        objects_a = set(conn.execute(text(DATA_OBJECTS_QUERY)).scalars())
    with b.connect() as conn:
        objects_b = set(conn.execute(text(DATA_OBJECTS_QUERY)).scalars())

    if objects_a != objects_b:
        ok = False
        print("  object list: DIFFERENT")
        show(name_a, objects_a - objects_b)
        show(name_b, objects_b - objects_a)

    for name in sorted(objects_a & objects_b):
        da, db = read_object(a, name), read_object(b, name)
        if list(da.columns) != list(db.columns):
            ok = False
            print(f"  {name}: DIFFERENT columns")
            continue
        if da.equals(db):
            print(f"  {name}: identical ({len(da)} rows)")
            continue
        ok = False
        print(f"  {name}: DIFFERENT ({len(da)} vs {len(db)} rows)")
        merged = da.merge(db, how="outer", indicator=True)
        show(name_a, [tuple(r) for r in merged[merged["_merge"] == "left_only"].drop(columns="_merge").values])
        show(name_b, [tuple(r) for r in merged[merged["_merge"] == "right_only"].drop(columns="_merge").values])
    return ok


def main():
    parser = argparse.ArgumentParser(description="Compare two life_dashboard databases.")
    parser.add_argument("database", help="name of the database to compare with the one in .env")
    parser.add_argument("--port", type=int, help="port of the second database (default: same as .env)")
    args = parser.parse_args()

    a = get_engine()
    b_url = a.url.set(database=args.database)
    if args.port:
        b_url = b_url.set(port=args.port)
    b = create_engine(b_url)
    # Show the port so two databases with the same name can be told apart.
    name_a = f"{a.url.database}:{a.url.port}"
    name_b = f"{b.url.database}:{b.url.port}"
    print(f"comparing '{name_a}' with '{name_b}'")

    structure_ok = compare_structure(a, b, name_a, name_b)
    data_ok = compare_data(a, b, name_a, name_b)

    if structure_ok and data_ok:
        print("result: IDENTICAL")
    else:
        print("result: DIFFERENT")
        sys.exit(1)


if __name__ == "__main__":
    main()
