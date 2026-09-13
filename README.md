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

**Phase 1 — Project foundation** ✅ complete. Phase 2 (RAW ingestion) starting next. 
See [`docs/roadmap.md`](docs/roadmap.md) for the full 9-phase plan, from raw ingestion 
through Airflow orchestration to a public, portfolio-ready release.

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
