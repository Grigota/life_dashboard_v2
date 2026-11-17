import glob
import os
import re
import sys
import time
from datetime import datetime

import pandas as pd
import requests
from sqlalchemy import text

from src.ctl import finish_run_failure, finish_run_success, start_run
from src.db import get_engine

SNAPSHOTS_DIR = "data/finance/snapshots"
CURRENCIES = ["USD", "EUR", "RUB", "AED"]
# exchangerate.host blocks quick bursts of calls (and wrongly reports it as a quota error),
# so wait before each real API call. Skipped dates don't wait.
API_PAUSE_SECONDS = 2


def get_snapshot_dates():
    """
    For each snapshot file, extract year+month from the filename and the
    day from the file's contents, to know which calendar dates need an
    FX rate. Used only to decide what to request — not stored as-is.
    """
    dates = []
    for filepath in sorted(glob.glob(f"{SNAPSHOTS_DIR}/*.csv")):
        match = re.search(r"(\d{4})-(\d{2})", filepath)
        year, month = match.group(1), match.group(2)

        df = pd.read_csv(filepath)
        df.columns = df.columns.str.strip().str.lower()
        unique_days = df["day"].unique()

        if len(unique_days) != 1:
            raise ValueError(f"{filepath}: expected one snapshot day, found {unique_days}")

        day = int(unique_days[0])
        dates.append(f"{year}-{month}-{day:02d}")

    return dates


def rates_exist_for_date(engine, date):
    """
    Skip the API call entirely if we already have rates for this date —
    avoids wasting quota on reruns.
    """
    query = text("SELECT 1 FROM raw.fx_rates WHERE date = :date LIMIT 1")
    with engine.connect() as conn:
        result = conn.execute(query, {"date": date}).fetchone()
    return result is not None


def fetch_rates(date):
    """
    Call the API for one historical date, source=USD, requesting every
    currency we currently track. Returns the raw JSON response.
    Error messages never contain the URL: requests puts the access_key into it.
    """
    api_key = os.getenv("FX_API_KEY")
    if not api_key:
        raise ValueError("FX_API_KEY is not set in .env")

    url = "https://api.exchangerate.host/historical"
    params = {
        "access_key": api_key,
        "date": date,
        "source": "USD",
        "currencies": ",".join(CURRENCIES),
    }

    try:
        response = requests.get(url, params=params, timeout=30)
    except requests.RequestException as e:
        # Only the error type (e.g. ConnectionError, ReadTimeout), not its text with the URL.
        raise ValueError(f"API request failed for {date}: {type(e).__name__}") from None

    if response.status_code != 200:
        raise ValueError(f"API returned HTTP {response.status_code} for {date}")

    try:
        data = response.json()
    except ValueError:
        raise ValueError(f"API returned a response that is not JSON for {date}") from None

    if not data.get("success"):
        raise ValueError(f"API call failed for {date}: {data.get('error')}")

    return data


def load_to_raw(engine, data, run_id):
    """
    Store the API's quotes literally, one row per currency pair.
    No conversion math — RAW mirrors exactly what the API returned.
    """
    date = data["date"]
    timestamp = data["timestamp"]
    quotes = data["quotes"]  # e.g. {"USDRUB": 72.45, "USDAED": 3.67, ...}

    rows = [
        {
            "date": date,
            "currency_pair": pair,
            "rate": rate,
            "rate_timestamp": timestamp,
            "loaded_at": datetime.now(),
            "api_run_id": run_id,
        }
        for pair, rate in quotes.items()
    ]
    df = pd.DataFrame(rows)

    with engine.begin() as conn:
        conn.execute(text("DELETE FROM raw.fx_rates WHERE date = :date"), {"date": date})
        df.to_sql("fx_rates", conn, schema="raw", if_exists="append", index=False)


def process_date(engine, date):
    """Returns 'loaded', 'skipped' or 'failed'."""
    if rates_exist_for_date(engine, date):
        return "skipped"  # already have rates for this date, nothing to do

    run_id = start_run(engine, source_type="api", source_name=date)

    try:
        time.sleep(API_PAUSE_SECONDS)
        data = fetch_rates(date)
        load_to_raw(engine, data, run_id)
        finish_run_success(engine, run_id)
        print(f"{date}: loaded ({len(data['quotes'])} rates)")
        return "loaded"
    except Exception as e:
        finish_run_failure(engine, run_id, e)
        print(f"{date}: FAILED — {e}")
        return "failed"


def main():
    engine = get_engine()
    dates = get_snapshot_dates()
    if not dates:
        # FX dates come from the snapshot files. No snapshots means a wrong
        # path or Docker mount: fail loudly instead of a silent green run.
        print(f"fx ingestion: no snapshot files found in {SNAPSHOTS_DIR}")
        sys.exit(1)

    results = {"loaded": [], "skipped": [], "failed": []}
    for date in dates:
        status = process_date(engine, date)
        results[status].append(date)

    # One summary line, always printed, even when nothing was fetched.
    print(
        f"fx ingestion: {len(dates)} dates needed, "
        f"{len(results['loaded'])} loaded, "
        f"{len(results['skipped'])} skipped, "
        f"{len(results['failed'])} failed"
    )

    if results["failed"]:
        print(f"fx ingestion: failed dates: {', '.join(results['failed'])}")
        sys.exit(1)


if __name__ == "__main__":
    main()