# life_dashboard v2

A personal end-to-end Data Engineering project — and a working dashboard for
tracking four areas of my life: **financial**, **mental**, **physical**, and
**social** health.

This is a clean rebuild of [`life_dashboard` v1](#), applying lessons learned
about data modeling, validation, and version control hygiene to a more mature
architecture.

## Why this exists

Two goals, equally real:

1. A dashboard I actually use monthly to track savings, capital growth, deep
   work, and other personal metrics.
2. A portfolio project demonstrating practical Data Engineering skills —
   incremental ingestion, layered data modeling, orchestration, and CI — on
   real, self-generated data.

## Architecture

```text
CSV / API
    ↓
RAW    — source data, preserved as received
    ↓
STG    — cleaned, validated, standardised
    ↓
DWH    — reusable facts & dimensions
    ↓
MART   — dashboard-ready datasets per pillar
    ↓
Tableau
```

A parallel `ctl` schema tracks file processing, validation results, and
pipeline metadata — so failures are visible rather than silent.

Full design rationale lives in [`docs/project_logic.md`](docs/project_logic.md).

## Status

**Phases 1–8** ✅ complete: RAW → STG → DWH → MART for all four pillars, and a
reproducible Docker setup. Next: Airflow orchestration (Phase 9).
See [`docs/roadmap.md`](docs/roadmap.md) for the full plan.

## Tech stack

| Layer          | Technology                    |
|----------------|--------------------------------|
| Ingestion      | Python (pandas)                |
| Database       | PostgreSQL                     |
| Transformation | SQL (raw → stg → dwh → mart)   |
| Orchestration  | Apache Airflow                 |
| Environment    | Docker / Docker Compose        |
| CI             | GitHub Actions                 |
| Testing        | pytest                         |
| Visualization  | Tableau Public                 |

## Run with Docker

You need [Docker Desktop](https://www.docker.com/products/docker-desktop/), an
[exchangerate.host](https://exchangerate.host) API key, and source files in `data/`:

```text
data/
├── finance/transactions/transactions_YYYY-MM.csv
├── finance/snapshots/snapshots_YYYY-MM.csv
├── mental/mental_YYYY-MM.csv
├── social/social_YYYY-MM.csv
└── physical/apple_health_export/export.xml
```

**1. Configure.** Copy the example file and fill in a password and the API key:

```bash
cp .env.example .env
```

**2. Start the database** (Postgres 18, reachable from your machine on port 5433):

```bash
docker compose up -d db
```

**3. Build the database structure** (schemas, tables, lookups, foreign keys, mart views).
Safe to run any number of times:

```bash
docker compose run --rm app
```

**4. Run the pipeline**, layer by layer:

```bash
docker compose run --rm app sh -c "python -m src.ingestion.ingestion_fx_rates && python -m src.ingestion.ingestion_transactions && python -m src.ingestion.ingestion_snapshots && python -m src.ingestion.ingestion_mental && python -m src.ingestion.ingestion_social && python -m src.ingestion.ingestion_health"
docker compose run --rm app sh -c "python -m src.staging.staging_fx_rates && python -m src.staging.staging_transactions && python -m src.staging.staging_snapshots && python -m src.staging.staging_mental && python -m src.staging.staging_social && python -m src.staging.staging_health"
docker compose run --rm app python -m src.dwh.dwh_load
```

Each script exits with a non-zero code if anything fails, so `&&` stops at the
first failure. Rerunning is safe: files already loaded are skipped.

**5. See the results.** Connect any SQL client to `localhost:5433` with the
user and password from `.env`. Dashboard-ready views are in the `mart` schema.

**Stopping:** `docker compose down` removes the containers but keeps the data
(named volume `pgdata`). `docker compose down -v` deletes the data too.

### Run without Docker

With a local PostgreSQL 18 and Python 3.12. Create the venv with `python3.12`
explicitly: plain `python3` may be an older Python (on macOS it is 3.9), and the
pinned packages need 3.11+.

```bash
python3.12 -m venv venv && source venv/bin/activate
python --version                  # must print Python 3.12.x
pip install -r requirements.txt
cp .env.example .env              # then fill in your local connection
python3 -m scripts.init_db
```

Then run the same pipeline steps with `python3 -m ...`.

### Verify a rebuild

`scripts/compare_dbs.py` compares two databases (structure, every mart, every
lookup). It was used to confirm that a database rebuilt from this repo — locally
and in Docker — matches the original exactly:

```bash
python3 -m scripts.compare_dbs life_dashboard --port 5433
```

## Repository structure

See [`docs/repo_structure.md`](docs/repo_structure.md) for the current,
kept-up-to-date folder layout.

## Data privacy

Real personal data (financial, health, etc.) never enters version control —
`data/` is gitignored in full. Only the pipeline code, SQL, and documentation
are public.

## Metric definitions

Dashboard metrics and how they're calculated are documented in
[`docs/metrics.md`](docs/metrics.md).
