.
├── .DS_Store
├── .env
├── .gitignore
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
│   │   │   └── snapshots_2026-08.csv
│   │   └── transactions
│   │       ├── .DS_Store
│   │       ├── transactions_2026-01.csv
│   │       ├── transactions_2026-02.csv
│   │       ├── transactions_2026-03.csv
│   │       ├── transactions_2026-04.csv
│   │       ├── transactions_2026-05.csv
│   │       ├── transactions_2026-06.csv
│   │       ├── transactions_2026-07.csv
│   │       └── transactions_2026-08.csv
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
├── requirements.txt
├── sql
│   ├── .gitkeep
│   ├── 000_create_schemas.sql
│   ├── 001_init_raw.sql
│   ├── 002_init_ctl.sql
│   ├── 003_add_snapshot_currency.sql
│   ├── dwh
│   │   └── .gitkeep
│   ├── mart
│   │   └── .gitkeep
│   └── stg
│       └── .gitkeep
├── src
│   ├── .DS_Store
│   ├── __init__.py
│   ├── ctl.py
│   ├── db.py
│   └── ingestion
│       ├── __init__.py
│       ├── fx_rates.py
│       ├── snapshots.py
│       └── transactions.py
└── tests
    └── .gitkeep

18 directories, 70 files