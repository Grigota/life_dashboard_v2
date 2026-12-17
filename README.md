# life_dashboard v2

![CI](https://github.com/Grigota/life_dashboard_v2/actions/workflows/ci.yml/badge.svg)

An end-to-end Data Engineering project on my own real data. Every month it
collects data about four areas of my life (**financial**, **mental**, **physical**
and **social**), validates it, models it in PostgreSQL and produces the metrics
for my dashboard. It replaced the Excel / Power Query dashboards I used before.

**[View the live dashboard on Tableau Public →](https://public.tableau.com/views/life_dashboard_public/LifeDashboardII)**

[![Life Dashboard on Tableau Public](docs/images/dashboard.png)](https://public.tableau.com/views/life_dashboard_public/LifeDashboardII)

## What it does

- **Incremental, idempotent ingestion** of monthly CSVs, an Apple Health export
  and FX rates from an API. A corrected file is detected by its hash and reprocessed.
- **Data validation in staging.** A bad file is rejected as a whole, the error is
  logged, and its last good version stays in place.
- **Layered warehouse** in PostgreSQL: raw → staging → facts and dimensions → mart views.
- **Orchestration with Airflow**, scheduled monthly. A failure in one pillar does
  not block the others.
- **Reproducible with Docker**, tested with pytest and linted with ruff in GitHub Actions.

## Architecture

```mermaid
flowchart TD
    subgraph SRC["Sources"]
        A["Finance CSVs"]
        B["FX rates API"]
        C["Deep work CSVs"]
        D["Social CSVs"]
        E["Apple Health export"]
    end

    subgraph PG["PostgreSQL, orchestrated by Airflow"]
        RAW["RAW<br/>source data as received"]
        STG["STG<br/>validated and standardised"]
        DWH["DWH<br/>facts and dimensions"]
        MART["MART<br/>views with dashboard metrics"]
        CTL["CTL<br/>pipeline runs and errors"]
        RAW --> STG --> DWH --> MART
        RAW -.-> CTL
        STG -.-> CTL
    end

    SRC --> RAW
    MART -->|CSV export of public views| T["Tableau Public"]
```

More detail: [project logic](docs/project_logic.md), [data model](docs/data_model.md),
[business rules](docs/business_rules.md), [data dictionary](docs/data_dictionary.md),
[roadmap](docs/roadmap.md).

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

**4. Run the pipeline** (ingestion → staging → dwh):

```bash
docker compose run --rm app python -m scripts.run_pipeline
```

It stops at the first step that fails and says which one. Rerunning is safe:
files already loaded are skipped. Each step can also be run on its own, e.g.
`docker compose run --rm app python -m src.ingestion.ingestion_social`.

**5. See the results.** Connect any SQL client to `localhost:5433` with the
user and password from `.env`. Dashboard-ready views are in the `mart` schema.

**Stopping:** `docker compose down` removes the containers but keeps the data
(named volume `pgdata`); `docker compose up -d db` brings it back.
`docker compose down -v` deletes the data too.

### Run without Docker

With a local PostgreSQL 18 and Python 3.12. Create the venv with `python3.12`
explicitly: plain `python3` may be an older Python (on macOS it is 3.9), and the
pinned packages need 3.11+. `python --version` must print `Python 3.12.x`,
and `.env` needs your local connection (port 5432).

```bash
python3.12 -m venv venv && source venv/bin/activate
python --version
pip install -r requirements.txt
cp .env.example .env
python3 -m scripts.init_db
python3 -m scripts.run_pipeline
```

### Verify a rebuild

`scripts/compare_dbs.py` compares two databases (structure, every mart, every
lookup). It was used to confirm that a database rebuilt from this repo — locally
and in Docker — matches the original exactly:

```bash
python3 -m scripts.compare_dbs life_dashboard_clean
python3 -m scripts.compare_dbs life_dashboard --port 5433
```

The first database is always the one in `.env`. The argument is the second one,
on the same port unless `--port` is given: the first line compares with another
database on the same server (5432), the second with the database in Docker (5433).

## Orchestrate with Airflow

Airflow runs the same steps as `scripts.run_pipeline`, as one task per step, on a
monthly schedule. The DAG is [`dags/life_dashboard.py`](dags/life_dashboard.py).

```text
finance  : transactions, snapshots, fx_rates   (ingest → stage)
mental   : mental                              (ingest → stage)
social   : social                              (ingest → stage)
physical : health                              (ingest → stage)
                        ↓
                    dwh_load     runs even if a pillar failed
                        ↓
                     watcher     fails the run if any task failed
```

### Start it

Do steps 1–3 of "Run with Docker" first. Then:

**1. Set `HOST_DATA_DIR`** in `.env` to the full path of `data/` on your machine,
e.g. `/Users/you/life_dashboard_v2/data`.

**2. Build the pipeline image and start Airflow:**

```bash
docker compose build app
docker compose up -d airflow
```

**3. Open <http://localhost:8080>.** If the `life_dashboard` DAG is paused, switch
it on, then press **Trigger**. Each task's log shows what it did, e.g.
`mental ingestion: 5 files found, 0 loaded, 5 skipped, 0 failed`.

The DAG connects task containers to the Compose network
`life_dashboard_v2_default`. `docker-compose.yml` sets the project name
(`name: life_dashboard_v2`), so this works whatever the folder is called.

### How it works

- **One task = one container.** Airflow does not install this project's packages.
  Each task starts a container from the `app` image (DockerOperator), runs one
  module, and exits, so a step behaves the same by hand, in `run_pipeline`, and
  in Airflow. A task fails when its module exits non-zero.
- **A failed pillar does not block the others.** Each pillar is its own task
  group. `dwh_load` uses `trigger_rule="all_done"`, so it runs even when a pillar
  failed. This is safe because a failed STG load keeps that file's last good rows.
- **A failure is still visible.** Airflow decides a run's state from its last
  tasks only, and `dwh_load` succeeds even after a pillar failed. The `watcher`
  task runs only when some task failed, and fails too, so the run is marked failed.
- **No separate validation or MART tasks.** Validation happens inside each
  staging step (a file is accepted or rejected as a whole), and the marts are
  views on DWH, so there is nothing to refresh.
- **One dependency between sources.** `stage_snapshots` waits for `stage_fx_rates`,
  because snapshot validation needs the FX rate for the snapshot date. All other
  sources run in parallel.
- **Retries only for FX rates** (2 retries, 5 minutes apart): an API can fail for
  a moment, but a bad CSV fails the same way every time.
- **Schedule:** the 2nd of each month at 14:00 UTC, with `catchup=False`. Airflow
  only runs while Docker is running, so a missed run is started by hand. Runs
  are safe to repeat: files already loaded are skipped.

### Trade-offs of this setup

- **Small on purpose.** One Airflow container (`airflow standalone`,
  LocalExecutor) instead of the multi-container Celery setup from the Airflow
  docs, which is built for many tasks on many machines. Airflow's own records
  live in a separate `airflow` database in the same Postgres container, created
  by `docker/postgres/create_airflow_db.sql` on a fresh volume. The DAG itself
  would not change in a bigger setup.
- **Docker socket.** The Airflow container mounts `/var/run/docker.sock` so it
  can start task containers. Anything with that access can control Docker on
  the machine. Acceptable for a local, single-user project; not for a shared server.
- **No login page.** The UI has no password and is published on `127.0.0.1`
  only, so it is reachable just from this machine.

## Repository structure

See [`docs/repo_structure.md`](docs/repo_structure.md) for the current,
kept-up-to-date folder layout.

## Data privacy

Raw personal data is never committed: `data/` is gitignored in full. The public
dashboard and its workbook in `tableau/` use only the `mart.public_*` views,
which show rates, percentages and selected personal metrics, with no money amounts.

## Metric definitions

Dashboard metrics and how they're calculated are documented in
[`docs/metrics.md`](docs/metrics.md).
