.
├── .DS_Store
├── .dockerignore
├── .env
├── .env.example
├── .github
│   └── workflows
│       └── ci.yml
├── .gitignore
├── .pytest_cache
│   ├── .gitignore
│   ├── CACHEDIR.TAG
│   ├── README.md
│   └── v
│       └── cache
│           ├── lastfailed
│           └── nodeids
├── .ruff_cache
│   ├── .gitignore
│   ├── 0.17.5
│   │   ├── 1276168282603405816
│   │   ├── 14803899069468346124
│   │   ├── 1482293599529791152
│   │   ├── 16492144542306288031
│   │   ├── 218578269111969674
│   │   ├── 2691406384572801183
│   │   ├── 4067419347229021733
│   │   └── 7688376634079285065
│   └── CACHEDIR.TAG
├── Dockerfile
├── README.md
├── dags
│   ├── .gitkeep
│   └── life_dashboard.py
├── data
│   ├── .DS_Store
│   ├── finance
│   │   ├── .DS_Store
│   │   ├── snapshots
│   │   │   ├── .DS_Store
│   │   │   ├── snapshots_2026-01.csv
│   │   │   ├── snapshots_2026-02.csv
│   │   │   ├── snapshots_2026-03.csv
│   │   │   ├── snapshots_2026-04.csv
│   │   │   ├── snapshots_2026-05.csv
│   │   │   ├── snapshots_2026-06.csv
│   │   │   ├── snapshots_2026-07.csv
│   │   │   ├── snapshots_2026-08.csv
│   │   │   ├── snapshots_2026-09.csv
│   │   │   ├── snapshots_2026-10.csv
│   │   │   └── snapshots_2026-11.csv
│   │   └── transactions
│   │       ├── .DS_Store
│   │       ├── transactions_2026-01.csv
│   │       ├── transactions_2026-02.csv
│   │       ├── transactions_2026-03.csv
│   │       ├── transactions_2026-04.csv
│   │       ├── transactions_2026-05.csv
│   │       ├── transactions_2026-06.csv
│   │       ├── transactions_2026-07.csv
│   │       ├── transactions_2026-08.csv
│   │       ├── transactions_2026-09.csv
│   │       ├── transactions_2026-10.csv
│   │       └── transactions_2026-11.csv
│   ├── mental
│   │   ├── .DS_Store
│   │   ├── mental_2026-06.csv
│   │   ├── mental_2026-07.csv
│   │   ├── mental_2026-08.csv
│   │   ├── mental_2026-09.csv
│   │   ├── mental_2026-10.csv
│   │   └── mental_2026-11.csv
│   ├── physical
│   │   ├── .DS_Store
│   │   ├── apple_health_export
│   │   │   ├── export.xml
│   │   │   └── export_cda.xml
│   │   └── archive
│   │       ├── .DS_Store
│   │       └── apple_health_export
│   │           ├── export.xml
│   │           └── export_cda.xml
│   └── social
│       ├── .DS_Store
│       ├── archive
│       │   └── social_2026-06.csv
│       ├── social_2026-09.csv
│       ├── social_2026-10.csv
│       └── social_2026-11.csv
├── docker
│   └── postgres
│       └── create_airflow_db.sql
├── docker-compose.yml
├── docs
│   ├── .DS_Store
│   ├── business_rules.md
│   ├── data_dictionary.md
│   ├── data_model.md
│   ├── metrics.md
│   ├── project_logic.md
│   ├── repo_structure.md
│   └── roadmap.md
├── note.md
├── pytest.ini
├── requirements.txt
├── ruff.toml
├── scripts
│   ├── __init__.py
│   ├── compare_dbs.py
│   ├── export_tableau.py
│   ├── init_db.py
│   └── run_pipeline.py
├── sql
│   ├── .DS_Store
│   ├── .gitkeep
│   ├── 000_create_schemas.sql
│   ├── 001_init_raw.sql
│   ├── 002_init_ctl.sql
│   ├── 004_add_ctl_foreign_keys.sql
│   ├── 005_init_raw_mental.sql
│   ├── 006_init_raw_social.sql
│   ├── 007_init_raw_health.sql
│   ├── dwh
│   │   ├── .gitkeep
│   │   ├── 001_create_dim_date.sql
│   │   ├── 002_create_dim_currency.sql
│   │   ├── 003_create_dim_transaction_category.sql
│   │   ├── 004_create_dim_capital_category.sql
│   │   ├── 005_create_fact_transactions.sql
│   │   ├── 006_load_fact_transactions.sql
│   │   ├── 007_create_fact_fx_rates.sql
│   │   ├── 008_load_fact_fx_rates.sql
│   │   ├── 009_create_fact_snapshots.sql
│   │   ├── 010_load_fact_snapshots.sql
│   │   ├── 011_verify_dwh.sql
│   │   ├── 012_create_dim_mental_category.sql
│   │   ├── 013_create_fact_deep_work.sql
│   │   ├── 014_load_fact_deep_work.sql
│   │   ├── 015_create_dim_social_category.sql
│   │   ├── 016_create_fact_social_interactions.sql
│   │   ├── 017_load_fact_social_interactions.sql
│   │   ├── 018_create_dim_physical_metric.sql
│   │   ├── 019_create_fact_daily_steps.sql
│   │   ├── 020_load_fact_daily_steps.sql
│   │   ├── 021_create_fact_body_weight.sql
│   │   ├── 022_load_fact_body_weight.sql
│   │   ├── 023_create_fact_gym_sessions.sql
│   │   └── 024_load_fact_gym_sessions.sql
│   ├── mart
│   │   ├── .gitkeep
│   │   ├── 001_create_finance_snapshots_rub.sql
│   │   ├── 002_create_finance_fx_monthly.sql
│   │   ├── 003_create_finance_monthly_cashflow.sql
│   │   ├── 004_create_finance_savings_rate.sql
│   │   ├── 005_create_finance_capital_growth.sql
│   │   ├── 006_create_finance_capital_allocation.sql
│   │   ├── 007_create_finance_transactions_by_category.sql
│   │   ├── 008_create_mental_deep_work.sql
│   │   ├── 009_create_social_interactions.sql
│   │   ├── 010_create_physical_health.sql
│   │   ├── 011_create_public_kpis.sql
│   │   └── 012_create_public_capital_allocation.sql
│   └── stg
│       ├── .gitkeep
│       ├── 001_create_transactions_category_lookup.sql
│       ├── 002_create_transactions.sql
│       ├── 003_validate_transactions.sql
│       ├── 004_load_transactions.sql
│       ├── 005_create_fx_rates.sql
│       ├── 006_create_snapshot_category_lookup.sql
│       ├── 007_create_snapshots.sql
│       ├── 008_validate_fx_rates.sql
│       ├── 009_load_fx_rates.sql
│       ├── 010_validate_snapshots.sql
│       ├── 011_load_snapshots.sql
│       ├── 012_create_mental_category_lookup.sql
│       ├── 013_create_mental.sql
│       ├── 014_validate_mental.sql
│       ├── 015_load_mental.sql
│       ├── 016_create_social_category_lookup.sql
│       ├── 017_create_social.sql
│       ├── 018_validate_social.sql
│       ├── 019_load_social.sql
│       ├── 020_create_health_source_lookup.sql
│       ├── 021_create_health.sql
│       ├── 022_validate_health.sql
│       └── 023_load_health.sql
├── src
│   ├── .DS_Store
│   ├── __init__.py
│   ├── ctl.py
│   ├── db.py
│   ├── dwh
│   │   ├── __init__.py
│   │   └── dwh_load.py
│   ├── ingestion
│   │   ├── .DS_Store
│   │   ├── __init__.py
│   │   ├── ingestion_fx_rates.py
│   │   ├── ingestion_health.py
│   │   ├── ingestion_mental.py
│   │   ├── ingestion_snapshots.py
│   │   ├── ingestion_social.py
│   │   └── ingestion_transactions.py
│   └── staging
│       ├── __init__.py
│       ├── staging_fx_rates.py
│       ├── staging_health.py
│       ├── staging_mental.py
│       ├── staging_snapshots.py
│       ├── staging_social.py
│       └── staging_transactions.py
├── tableau
│   ├── .DS_Store
│   └── life_dashboard_public.twbx
├── tableau_exports
│   ├── .DS_Store
│   ├── finance_capital_allocation.csv
│   ├── finance_capital_growth.csv
│   ├── finance_fx_monthly.csv
│   ├── finance_monthly_cashflow.csv
│   ├── finance_savings_rate.csv
│   ├── finance_snapshots_rub.csv
│   ├── finance_transactions_by_category.csv
│   ├── mental_deep_work.csv
│   ├── physical_health.csv
│   ├── public
│   │   ├── public_capital_allocation.csv
│   │   └── public_kpis.csv
│   └── social_interactions.csv
└── tests
    ├── .DS_Store
    ├── .gitkeep
    ├── conftest.py
    ├── ingestion
    │   ├── __init__.py
    │   ├── ingestion_test_fx_rates.py
    │   ├── ingestion_test_health.py
    │   ├── ingestion_test_mental.py
    │   ├── ingestion_test_social.py
    │   └── ingestion_test_transactions.py
    ├── mart
    │   ├── __init__.py
    │   ├── mart_test_mental_deep_work.py
    │   ├── mart_test_physical_health.py
    │   ├── mart_test_public.py
    │   └── mart_test_social_interactions.py
    └── staging
        ├── __init__.py
        ├── staging_test_health.py
        ├── staging_test_mental.py
        ├── staging_test_social.py
        └── staging_test_transactions.py

39 directories, 214 files