.
├── .DS_Store
├── .env
├── .gitignore
├── .pytest_cache
│   ├── .gitignore
│   ├── CACHEDIR.TAG
│   ├── README.md
│   └── v
│       └── cache
│           ├── lastfailed
│           └── nodeids
├── Dockerfile
├── README.md
├── dags
│   └── .gitkeep
├── data
│   ├── .DS_Store
│   ├── finance
│   │   ├── .DS_Store
│   │   ├── fx_rates
│   │   │   ├── fxrates_2026-01.csv
│   │   │   ├── fxrates_2026-02.csv
│   │   │   ├── fxrates_2026-03.csv
│   │   │   ├── fxrates_2026-04.csv
│   │   │   ├── fxrates_2026-05.csv
│   │   │   ├── fxrates_2026-06.csv
│   │   │   ├── fxrates_2026-07.csv
│   │   │   └── fxrates_2026-08.csv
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
│   │   │   └── snapshots_2026-09.csv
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
│   │       └── transactions_2026-09.csv
│   ├── mental
│   │   ├── .DS_Store
│   │   ├── mental_2026-06.xlsx
│   │   ├── mental_2026-07.csv
│   │   └── mental_2026-08.csv
│   ├── physical
│   │   ├── .DS_Store
│   │   ├── Health data file.csv
│   │   └── Health data file.xlsx
│   └── social
│       ├── .DS_Store
│       └── social_2026-06.csv
├── docker-compose.yml
├── docs
│   ├── .DS_Store
│   ├── business_rules.md
│   ├── data_dictionary.md
│   ├── metrics.md
│   ├── project_logic.md
│   ├── repo_structure.md
│   └── roadmap.md
├── note.md
├── pytest.ini
├── requirements.txt
├── sql
│   ├── .DS_Store
│   ├── .gitkeep
│   ├── 000_create_schemas.sql
│   ├── 001_init_raw.sql
│   ├── 002_init_ctl.sql
│   ├── 003_add_snapshot_currency.sql
│   ├── 004_add_ctl_foreign_keys.sql
│   ├── dwh
│   │   └── .gitkeep
│   ├── mart
│   │   └── .gitkeep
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
│       └── 011_load_snapshots.sql
├── src
│   ├── .DS_Store
│   ├── __init__.py
│   ├── ctl.py
│   ├── db.py
│   ├── ingestion
│   │   ├── __init__.py
│   │   ├── fx_rates.py
│   │   ├── snapshots.py
│   │   └── transactions.py
│   └── staging
│       ├── __init__.py
│       ├── fx_rates.py
│       ├── snapshots.py
│       └── transactions.py
└── tests
    ├── .gitkeep
    ├── ingestion
    │   ├── __init__.py
    │   └── test_transactions.py
    └── staging
        ├── __init__.py
        └── test_transactions.py

24 directories, 99 files