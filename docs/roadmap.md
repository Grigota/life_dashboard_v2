# life_dashboard v2 — Roadmap

## Goal

Build a serious, end-to-end Data Engineering portfolio project from the existing `life_dashboard` project.

The project should demonstrate:

- CSV and API ingestion
- incremental loading
- RAW / STG / DWH / MART architecture
- data quality and automated tests
- SQL-based transformations
- Airflow orchestration
- Docker
- Tableau dashboard
- GitHub Actions / CI
- clear technical documentation

The project will continue to serve as a personal dashboard, so the architecture should remain practical for real personal data rather than becoming unnecessarily complex.

---

## Starting Point — 19 August 2026

The original `life_dashboard` project already provides a working foundation:

- Python ETL
- Pandas
- PostgreSQL
- SQLAlchemy / psycopg2
- DBeaver
- SQL analytics
- reusable SQL views
- incremental loading concept with `loaded_files`
- Tableau dashboard
- financial data covering approximately 7 months
- mental/deep-work data covering approximately 1 full month

The existing project is treated as **v1 / learning project**.

The new repository/project will be a clean **v2 / portfolio project** based on the lessons learned from v1.

---

# Phase 1 — Project foundation
## Weeks 1–2

### Objectives

Create the clean v2 repository and establish the target architecture before adding new technologies.

### Tasks

- [done] Create `life_dashboard_v2` repository
- [done] Create initial project structure
- [done] Create PostgreSQL schemas:
  - [done] `raw`
  - [done] `stg`
  - [done] `dwh`
  - [done] `mart`
  - [done] `ctl`
- [done] Define initial tables
- [done] Move/prepare existing financial data for v2
- [done] Document architecture
- [done] Create initial README
- [done] Create `.gitignore`
- [done] Establish meaningful Git commit convention

### Deliverable

A clean repository with a documented architecture and empty/initial database structure.

---

# Phase 2 — RAW ingestion
## Weeks 3–4

### Objectives

Build reliable ingestion from personal CSV files and external API data.

### Tasks

- [done] Implement transaction CSV ingestion
- [done] Implement snapshot CSV ingestion
- [done] Implement FX-rate API ingestion
- [done] Store source data in `raw`
- [done] Preserve source metadata
- [done] Implement file-version identification using file hash
- [done] Develop `ctl.file_runs`
- [done] Handle successful and failed ingestion attempts
- [done] Make ingestion idempotent

### Deliverable

A pipeline that can safely ingest CSV/API sources into `raw` without creating duplicate processing.

---

# Phase 3 — STG transformations and data quality
## Weeks 5–7

### Objectives

Create the clean staging layer and formalise the validation rules already developed in v1.

### Tasks

- [done] Create `stg.transactions`
- [done] Create `stg.snapshots`
- [done] Create `stg.fx_rates`
- [done] Move transformations from Python into appropriate SQL where practical
- [done] Construct full dates from source filename + day
- [done] Standardise categories
- [done] Validate required columns (RAW checks column existence; STG relies on that)
- [done] Validate data types
- [done] Validate dates/days
- [done] Validate amounts
- [done] Validate reference values
- [done] Implement business rules 
- [done] Decide how invalid records are reported/quarantined (whole-file rejection, message in ctl.pipeline_runs.error_message)
- [done] Add `ctl` validation/error information
- [done] Add automated tests for important transformation logic (Python-level for transactions only; SQL-level deferred to Phase 6)

### Example business rule

`interest` must have a positive amount.

Invalid source data should not silently be corrected.

### Deliverable

A reliable:

```text
RAW → validation → STG
```

pipeline where clean data is published to staging and bad data is clearly reported.

---

# Phase 4 — DWH model
## Weeks 8–10

### Objectives

Replace the current analytical views/tables with a reusable dimensional model.

### Tasks

- [done] Design dimensions
- [done] Create `dwh.dim_date`
- [done] Create `dwh.dim_currency`
- [done] Create transaction category dimension
- [done] Create capital category dimension
- [done] Design fact tables
- [done] Create `dwh.fact_transactions`
- [done] Create `dwh.fact_snapshots`
- [done] Create `dwh.fact_fx_rates`
- [done] Define grain for every fact table
- [done] Define primary/foreign keys
- [done] Load DWH from STG
- [done] Verify data consistency
- [done] Document the data model

### Deliverable

A clean analytical warehouse containing reusable facts and dimensions.

---

# Phase 5 — Data marts
## Weeks 11–12

### Objectives

Build analytical datasets specifically for the four life-health areas.

### Financial mart

- [ ] Monthly cashflow
- [ ] Savings rate
- [ ] Capital growth
- [ ] Capital allocation
- [ ] Expense analysis

### Mental mart

- [ ] Deep-work metrics
- [ ] Weekly/monthly aggregation as appropriate

### Physical mart

- [ ] Define initial metrics
- [ ] Build first analytical dataset if sufficient data exists

### Social mart

- [ ] Define initial metrics
- [ ] Build first analytical dataset if sufficient data exists

### Deliverable

A `mart` layer containing dashboard-ready datasets.

The amount of data in each area does not need to be equal. The architecture can be ready before enough historical data exists.

---

# Phase 6 — Docker
## Weeks 13–14

### Objectives

Make the project reproducible and easier to run on another machine.

### Tasks

- [ ] Create Dockerfile
- [ ] Create Docker Compose configuration
- [ ] Containerise PostgreSQL
- [ ] Containerise application/pipeline environment
- [ ] Configure environment variables
- [ ] Keep secrets out of Git
- [ ] Document local setup
- [ ] Verify that the project can be started from a clean environment

### Deliverable

A new user can clone the repository and start the project with documented Docker commands.

---

# Phase 7 — Airflow orchestration
## Weeks 15–16

### Objectives

Turn the separate ingestion and SQL steps into an orchestrated pipeline.

### Target DAG

```text
CSV / API
    ↓
RAW ingestion
    ↓
STG transformation + validation
    ↓
DWH loading
    ↓
MART refresh
```

### Tasks

- [ ] Set up Airflow
- [ ] Create first DAG
- [ ] Add ingestion tasks
- [ ] Add STG tasks
- [ ] Add validation tasks
- [ ] Add DWH tasks
- [ ] Add MART tasks
- [ ] Define task dependencies
- [ ] Handle task failures
- [ ] Test reruns
- [ ] Test corrected CSV reprocessing
- [ ] Document DAG

### Deliverable

A reproducible, scheduled/orchestrated end-to-end pipeline.

---

# Phase 8 — Tableau + GitHub Actions
## Week 17

### Objectives

Connect the final analytical layer to the dashboard and automate code checks.

### Tableau

- [ ] Connect Tableau to MART
- [ ] Rebuild financial dashboard using v2 data
- [ ] Add mental-health/deep-work dashboard elements
- [ ] Add other areas when data is sufficient
- [ ] Verify metric definitions against `docs/metrics.md`

### GitHub Actions

- [ ] Create CI workflow
- [ ] Install dependencies
- [ ] Run automated tests
- [ ] Check pipeline code
- [ ] Make workflow fail when tests fail

### Deliverable

A working dashboard backed by the v2 pipeline plus automated CI checks.

---

# Phase 9 — Finalisation and portfolio presentation
## Weeks 18–19

### Objectives

Make the project understandable to someone seeing it for the first time.

### Tasks

- [ ] Clean Python code
- [ ] Clean SQL
- [ ] Review naming conventions
- [ ] Review database structure
- [ ] Review tests
- [ ] Review Docker setup
- [ ] Review Airflow DAG
- [ ] Review Tableau dashboard
- [ ] Complete README
- [ ] Complete architecture documentation
- [ ] Complete data dictionary
- [ ] Complete metrics documentation
- [ ] Document data-quality/business rules
- [ ] Add architecture diagram
- [ ] Add screenshots of dashboard
- [ ] Add setup instructions
- [ ] Add example pipeline run
- [ ] Review Git history
- [ ] Prepare GitHub repository for public viewing
- [ ] Add project to LinkedIn portfolio/profile

### Deliverable

A complete, documented, public-facing Data Engineering portfolio project.

---

# Final Target Architecture

```text
                    CSV              API
                     │                │
                     └───────┬────────┘
                             ↓
                            RAW
                             ↓
                   validation / transform
                             ↓
                            STG
                             ↓
                            DWH
                             ↓
                           MART
                             ↓
                          Tableau


                    ┌──────────────┐
                    │     CTL      │
                    │ file_runs    │
                    │ validation  │
                    │   errors     │
                    └──────────────┘

Orchestration: Airflow
Environment: Docker
CI: GitHub Actions
Version control: Git/GitHub
Database: PostgreSQL
```

---

# Priority Rule

The project should prioritise **understanding and correctness over the number of technologies used**.

If time becomes limited, prioritise in this order:

1. RAW / STG / DWH architecture
2. Data quality
3. Incremental/reliable ingestion
4. Data marts
5. Docker
6. Airflow
7. Tableau integration
8. GitHub Actions
9. Additional technologies such as Spark

Apache Spark is **not required** for this project. The dataset is personal-scale, so PostgreSQL + Python + SQL is sufficient.

---

# Definition of Done — End of 2026

The project is considered complete when:

- [ ] Personal CSV data can be ingested incrementally
- [ ] FX data can be ingested from an API
- [ ] RAW data is preserved as received
- [ ] STG contains validated/standardised data
- [ ] DWH contains facts and dimensions
- [ ] MART contains dashboard-ready datasets
- [ ] Invalid data is detected and reported
- [ ] Corrected source files can be safely reprocessed
- [ ] Airflow orchestrates the pipeline
- [ ] Docker provides a reproducible environment
- [ ] Automated tests run through GitHub Actions
- [ ] Tableau consumes the MART layer
- [ ] Architecture and metrics are documented
- [ ] GitHub repository is portfolio-ready
- [ ] Project is presented on LinkedIn

---

# Guiding Principle

> Build one reliable end-to-end pipeline rather than adding technologies just to make the project look more advanced.

The finished project should demonstrate that I understand not only how to use individual Data Engineering tools, but also how the components work together as a system.
