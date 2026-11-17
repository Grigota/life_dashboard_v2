"""
Runs the whole pipeline in order: ingestion -> staging -> dwh.
Stops at the first step that fails and exits non-zero (the same as chaining
the steps with &&). Rerunning is safe: every step skips work already done.

Each step runs as its own process, exactly as if typed in the terminal,
so a step behaves the same here, by hand, or later as an Airflow task.

Run from the repo root (database structure must exist: scripts.init_db):
  python3 -m scripts.run_pipeline
  docker compose run --rm app python -m scripts.run_pipeline
"""
import subprocess
import sys

STEPS = [
    # RAW ingestion
    "src.ingestion.ingestion_fx_rates",
    "src.ingestion.ingestion_transactions",
    "src.ingestion.ingestion_snapshots",
    "src.ingestion.ingestion_mental",
    "src.ingestion.ingestion_social",
    "src.ingestion.ingestion_health",
    # STG validation + load
    "src.staging.staging_fx_rates",
    "src.staging.staging_transactions",
    "src.staging.staging_snapshots",
    "src.staging.staging_mental",
    "src.staging.staging_social",
    "src.staging.staging_health",
    # DWH full refresh (mart views read DWH directly, nothing to refresh)
    "src.dwh.dwh_load",
]


def main():
    for step in STEPS:
        print(f"-> {step}")
        # sys.executable = the same Python that runs this script (venv or container).
        result = subprocess.run([sys.executable, "-m", step], check=False)
        if result.returncode != 0:
            print(f"pipeline: FAILED at {step}")
            sys.exit(1)
    print(f"pipeline: all {len(STEPS)} steps succeeded")


if __name__ == "__main__":
    main()
