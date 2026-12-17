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
- Tableau dashboard covering all four life pillars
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

## Plan revision — 15 October 2026

Phases 2–4 were built for the financial pillar only, and the old Phase 5 jumped straight to marts for the other pillars without any RAW / STG / DWH work beneath them. The revised plan fixes this:

- All four pillars are now **in scope** for v2, because the dashboard metrics in `docs/metrics.md` cover all four.
- Each pillar gets the same repeatable pattern: source → RAW → STG → DWH → MART.
- Where real history is too short, **synthetic data** is used so the pipeline and metrics can be built and demonstrated (see "Synthetic data policy" below).
- Docker, Airflow, Tableau and CI move later (Phases 8–10), so the orchestrated DAG covers every pillar.

---

## The pillar pattern

Every pillar follows the same steps, so each one after finance should go faster:

1. Define the source format (monthly CSV, columns, valid values)
2. Define metrics (from `docs/metrics.md`) and business rules
3. RAW ingestion script + `ctl` run tracking (hash, idempotent)
4. STG table, lookup/reference values, validation SQL, load SQL
5. DWH fact (+ dimension if needed), grain defined, load, consistency check
6. MART dataset(s) matching the metric definitions
7. Tests for the important transformation logic
8. Documentation (data dictionary, business rules)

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

# Phase 2 — RAW ingestion (finance)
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

# Phase 3 — STG transformations and data quality (finance)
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
- [done] Add automated tests for important transformation logic (Python-level for transactions only; SQL-level deferred to the testing phase)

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

# Phase 4 — DWH model (finance)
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
- [done] Define primary/foreign keys (document them in the data model doc)
- [done] Load DWH from STG
- [done] Verify data consistency
- [done] Document the data model (`docs/data_model.md` with Mermaid ER diagram)

### Deliverable

A clean analytical warehouse containing reusable facts and dimensions.

---

# Phase 5 — Finance mart
## Weeks 11–12

### Objectives

Turn the finance DWH into dashboard-ready datasets, and get the first complete dashboard slice working end to end.

### Tasks

- [done] Confirm finance metric definitions in `docs/metrics.md` (savings rate annual, capital growth current month, in vs out last 12 months)
- [done] `mart.finance_monthly_cashflow`
- [done] `mart.finance_savings_rate` (incl. rolling rate shift as defined in the metrics notes)
- [done] `mart.finance_capital_growth`
- [done] `mart.finance_capital_allocation`
- [done] `mart.finance_expenses` (UPD: changed into `finance_transactions_by_category`)
- [done] RUB conversion of snapshots in the mart (triangulated via `rate_to_usd`)
- [done] Verify mart numbers against v1 dashboard values
- [done] Document finance marts in the data dictionary

### Deliverable

A finance `mart` layer whose numbers match v1 and are ready for Tableau.

---

# Phase 6 — Mental pillar (deep work)
## Weeks 13–14

### Objectives

Take the deep-work data from raw files to a mart, using the pillar pattern. This is the pillar with the most real data and proves the pipeline works beyond finance.

### Metrics (from `docs/metrics.md`)

- Deep work: trailing 12 months, average hours / week
- Active days: trailing 12 months, average days / week
- Active day: trailing 12 months, average hours / active day
- All with MoM change (difference between this month's and last month's trailing value)

### Tasks

- [done] Define source format (`day`, `amount` in minutes, `category` `DE` / `English` / `Other`; one row = one study session; zero days not recorded)
- [done] Convert `mental_2026-06.xlsx` to CSV so all files share one format
- [done] Define and document business rules (valid categories, amount > 0, zero days derived in the mart, tracked period = first day with data → last day with a row)
- [done] RAW ingestion: `raw.mental` + `src/ingestion/mental.py` with hash + `ctl` tracking
- [done] STG: `stg.mental`, `stg.mental_category_lookup`, validation SQL, load SQL (UPD: named `stg.mental` instead of `stg.deep_work`)
- [done] DWH: `dwh.fact_deep_work` (UPD grain: one row = one study session), `dwh.dim_mental_category`
- [done] DWH consistency check (row count, total minutes and minutes per category, STG vs DWH, in `011_verify_dwh.sql`)
- [done] `mart.mental_deep_work` (monthly grain, trailing 12-month window, zero days from `dim_date`, active-day logic)
- [done] Tests for week/active-day logic (deferred to the testing phase together with the other SQL-level tests)
- [done] Document in data dictionary, business rules, data model and metrics

### Deliverable

`mart.mental_deep_work` produced by the same RAW → STG → DWH → MART flow as finance.

---

# Phase 7 — Social and physical pillars
## Weeks 15–16

### Objectives

Build the remaining two pillars with the same pattern. Real history is short, so these use real data where it exists plus synthetic data to fill the gaps (see policy below).

### Social metrics (from `docs/metrics.md`)

- Family: trailing 12 months, average interactions / month
- Friends: trailing 12 months, average interactions / month
- Others: trailing 12 months, average interactions / month
- All with MoM change

### Physical metrics (from `docs/metrics.md`)

- Gym: trailing 12 months
- Steps: trailing 12 months
- Weight: latest month, average of daily averages
- All with MoM change

### Social tasks

- [done] Define source format from `social_2026-06.csv` (what one row means, valid categories)
- [done] Business rules and validation checks
- [done] RAW → STG → DWH (`dwh.fact_social`, category dimension)
- [done] `mart.social_contacts`
- [done] Tests and documentation

### Physical tasks

- [done] Inspect `Health data file.csv/.xlsx` and decide how it maps to a clean monthly format (one source per metric: gym, steps, weight)
- [done] Decide whether steps/weight need a different ingestion approach than monthly CSV
- [done] Business rules and validation checks (steps ≥ 0, weight in plausible range, etc.)
- [done] RAW → STG → DWH (`dwh.fact_physical` or one fact per metric, with grain documented)
- [done] `mart.physical_health`
- [done] Tests and documentation

### Synthetic data policy (real history is enough for every pillar, so no synthetic)

- [not needed] Generate synthetic data only where real history is insufficient (script in `scripts/`, output in a separate, clearly named folder)
- [not needed] Mark synthetic data clearly (folder name, README note, no mixing into real files)
- [not needed] Never present synthetic numbers as real in screenshots or on LinkedIn without saying so
- [not needed] Keep real data collection going so synthetic rows can be replaced over time

### Deliverable

All four pillars have a path from source to `mart`, even if some pillars hold limited or partly synthetic data.

---

# Phase 8 — Docker
## Weeks 17–18

### Objectives

Make the project reproducible and easier to run on another machine.

### Tasks

- [done] Create Dockerfile
- [done] Create Docker Compose configuration
- [done] Containerise PostgreSQL
- [done] Containerise application/pipeline environment
- [done] Configure environment variables
- [done] Keep secrets out of Git
- [done] Document local setup
- [done] Verify that the project can be started from a clean environment

### Deliverable

A new user can clone the repository and start the project with documented Docker commands.

---

# Phase 9 — Airflow orchestration
## Weeks 19–20

### Objectives

Turn the separate ingestion and SQL steps into an orchestrated pipeline covering every pillar.

### Target DAG

```text
CSV / API (finance, mental, social, physical)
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

- [done] Set up Airflow (one `airflow standalone` container, LocalExecutor, own `airflow` database)
- [done] Create first DAG (`example_mental`, later replaced by `life_dashboard`)
- [done] Add ingestion tasks (one task group per pillar)
- [done] Add STG tasks
- [not needed] Add validation tasks (validation runs inside each staging step)
- [done] Add DWH tasks
- [not needed] Add MART tasks (marts are views on DWH, nothing to refresh)
- [done] Define task dependencies
- [done] Handle task failures (a failed pillar does not block the others; `watcher` marks the run failed)
- [done] Test reruns
- [done] Test corrected CSV reprocessing
- [done] Document DAG (README "Orchestrate with Airflow" + DAG docstring)
- [done] Print a summary line in every ingestion script; empty source folder = failure
- [done] Schedule the DAG monthly (2nd of each month, 14:00 UTC)

### Deliverable

A reproducible, scheduled/orchestrated end-to-end pipeline.

---

# Phase 10 — Tableau + GitHub Actions
## Week 21

### Objectives

Connect the final analytical layer to the dashboard and automate code checks.

### Tableau

- [done] Connect Tableau to MART
- [done] Rebuild financial dashboard using v2 data
- [done] Add mental-health/deep-work dashboard
- [done] Add social-health dashboard
- [done] Add physical-health dashboard
- [done] Verify metric definitions against `docs/metrics.md`

### GitHub Actions

- [done] Create CI workflow
- [done] Install dependencies
- [done] Run automated tests
- [done] Check pipeline code
- [done] Make workflow fail when tests fail

### Deliverable

A working four-pillar dashboard backed by the v2 pipeline plus automated CI checks.

---

# Phase 11 — Finalisation and portfolio presentation
## Weeks 22–23

### Objectives

Make the project understandable to someone seeing it for the first time.

### Tasks

- [ ] Clean Python code
- [ ] Clean SQL
- [ ] Review naming conventions
- [ ] Review database structure
- [ ] Review tests (add SQL-level tests if time allows)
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
        CSV (finance, mental, social, physical)      API (FX)
                     │                                 │
                     └───────────────┬─────────────────┘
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
                    │ validation   │
                    │   errors     │
                    └──────────────┘

Orchestration: Airflow
Environment: Docker
CI: GitHub Actions
Version control: Git/GitHub
Database: PostgreSQL
```

---

# Timeline note

Weeks above are relative to the 19 August start. With the plan revision on 15 October, the target is to finish by the end of 2026, which leaves roughly 11 weeks. The schedule is tight. If it slips, follow the priority rule below instead of cutting quality in the early phases.

---

# Priority Rule

The project should prioritise **understanding and correctness over the number of technologies used**.

If time becomes limited, prioritise in this order:

1. RAW / STG / DWH architecture
2. Data quality
3. Incremental/reliable ingestion
4. Data marts (finance first, then mental, then social/physical)
5. Docker
6. Airflow
7. Tableau integration
8. GitHub Actions
9. Additional technologies such as Spark

If social/physical cannot be fully built in time, keep a minimal version (source format, RAW → STG → DWH, one mart) and document the rest as designed-but-not-built rather than leaving them out of the architecture.

Apache Spark is **not required** for this project. The dataset is personal-scale, so PostgreSQL + Python + SQL is sufficient.

---

# Definition of Done — End of 2026

The project is considered complete when:

- [done] Personal CSV data can be ingested incrementally
- [done] FX data can be ingested from an API
- [done] RAW data is preserved as received
- [done] STG contains validated/standardised data
- [done] DWH contains facts and dimensions
- [done] MART contains dashboard-ready datasets for all four pillars
- [done] Every metric in `docs/metrics.md` is produced by a mart
- [not needed] Synthetic data (if used) is clearly labelled
- [done] Invalid data is detected and reported
- [done] Corrected source files can be safely reprocessed
- [done] Airflow orchestrates the pipeline
- [done] Docker provides a reproducible environment
- [done] Automated tests run through GitHub Actions
- [done] Tableau consumes the MART layer
- [done] Architecture and metrics are documented
- [ ] GitHub repository is portfolio-ready
- [ ] Project is presented on LinkedIn

---

# Guiding Principle

> Build one reliable end-to-end pipeline rather than adding technologies just to make the project look more advanced.

The finished project should demonstrate that I understand not only how to use individual Data Engineering tools, but also how the components work together as a system.
