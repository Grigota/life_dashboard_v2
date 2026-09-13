# life_dashboard v2 — General Logic

## Purpose

`life_dashboard v2` is a personal end-to-end Data Engineering project.

It has two purposes:

1. Provide a useful personal dashboard for monitoring different areas of life.
2. Demonstrate practical Data Engineering skills using real personal data.

The four life pillars are:

- Financial health
- Mental health
- Physical health
- Social health

Financial health is currently the most developed area. Mental health has an initial deep-work dataset. Physical and social health can be expanded as useful data becomes available.

v2 is a clean rebuild of `life_dashboard v1`, using the lessons learned from the first version.

---

## Core data flow

```text
CSV / API
    ↓
RAW
    ↓
STG
    ↓
DWH
    ↓
MART
    ↓
Tableau
```

A separate control layer records what happens during the pipeline:

```text
CTL
├── file processing
├── validation results
└── pipeline metadata
```

---

## 1. Sources

### CSV

Personal data maintained by the user, such as:

- transactions
- capital snapshots
- deep-work records
- future physical/social datasets

### API

External reference data, currently:

- FX rates

Using both CSV and API ingestion demonstrates two common source patterns.

---

## 2. RAW layer

Schema:

```text
raw
```

Purpose:

> Store source data as received, with minimal transformation.

Examples:

```text
raw.transactions
raw.snapshots
raw.fx_rates
```

RAW should not contain analytical calculations or business corrections.

For example, a transaction source may contain:

```text
day | amount | category
10  | -100   | groceries
11  | 3000   | salary
```

The month/year can be derived later from the source filename. That transformation belongs outside the RAW representation.

---

## 3. Incremental file processing

The control layer contains something like:

```text
ctl.pipeline_runs
```

A file version is identified using a content hash:

```text
filename + file contents
        ↓
      hash
```

The control table records whether that version was successfully processed.

Example:

```text
transactions_2026-08.csv | ABC123 | failed
transactions_2026-08.csv | XYZ789 | success
```

If a CSV is corrected, its filename can remain unchanged while its contents and hash change. The corrected version can therefore be processed again.

For this personal project, RAW keeps the **latest accepted version** rather than multiple historical copies of the same source file. Processing history remains in `ctl.pipeline_runs`.

A safe conceptual flow is:

```text
new CSV
   ↓
temporary ingestion / validation
   ↓
accepted?
 ┌─┴─────────┐
NO          YES
 ↓            ↓
CTL       replace/current RAW
              ↓
             STG
```

A failed new version should not destroy the last known-good RAW version.

---

## 4. RAW → STG

Schema:

```text
stg
```

Purpose:

> Clean, standardise, transform and validate source data before it enters the analytical warehouse.

Typical transformations:

- construct complete dates
- convert data types
- standardise categories
- resolve reference values
- prepare foreign keys
- apply business rules

Example:

```text
RAW

day = 10
amount = -100
category = groceries
source_file = transactions_2026-08.csv
```

becomes:

```text
STG

transaction_date = 2026-08-10
amount = -100
category = Groceries
flow_type = Expense
```

SQL is preferred for database transformations, while Python is primarily responsible for source ingestion.

---

## 5. Data quality

Data quality is part of the pipeline.

### Technical checks

Examples:

- required columns exist
- day is within the allowed range
- amount is numeric
- amount is present
- category exists in reference data
- currency exists
- duplicates are detected where appropriate

### Business rules

Examples:

```text
Interest  → amount must be positive
Salary    → amount must be positive
Groceries → amount must be negative
```

The pipeline should not silently guess how to fix incorrect personal data.

For example:

```text
10,-100,interest
```

should be detected as invalid rather than automatically changed to `10,100,interest`.

The source CSV is corrected and the pipeline is rerun.

---

## 6. Handling invalid data

Preferred flow:

```text
RAW
 ↓
validation
 ├── valid → STG
 │
 └── invalid → CTL / validation error
```

For file-level validation, the whole file can be rejected rather than partially loaded.

The important principle is:

> Do not allow untrusted data to contaminate STG, DWH or MART.

The control layer makes failures visible so the source can be corrected.

---

## 7. DWH layer

Schema:

```text
dwh
```

Purpose:

> Store the reusable analytical data model.

The DWH contains facts and dimensions rather than dashboard-specific queries.

### Fact tables

`dwh.fact_transactions`

> One row = one financial transaction.

`dwh.fact_snapshots`

> One row = one capital position at a particular point in time.

`dwh.fact_fx_rates`

> One row = one FX-rate observation for a currency/date.

Transactions, snapshots and FX rates remain separate fact tables because they represent different business processes.

### Dimensions

Likely dimensions include:

```text
dwh.dim_date
dwh.dim_currency
dwh.dim_transaction_category
dwh.dim_capital_category
```

For example:

```text
category_id | category   | flow_type
------------+------------+----------
1           | Groceries  | Expense
2           | Transport  | Expense
3           | Salary     | Income
4           | Interest   | Income
```

The shared v1 `category_lookup` concept can therefore evolve into clearer dimensions in v2.

---

## 8. MART layer

Schema:

```text
mart
```

Purpose:

> Provide domain-specific, dashboard-ready analytical datasets.

Examples:

```text
mart.finance_monthly_cashflow
mart.finance_savings_rate
mart.finance_capital_growth
mart.finance_capital_allocation
mart.finance_expenses

mart.mental_deep_work

mart.physical_...
mart.social_...
```

The DWH answers:

> What clean, reusable data do I have?

The MART answers:

> What analytical dataset does this particular domain/dashboard need?

---

## 9. Life pillars

### Financial health

Current sources:

- transactions
- capital snapshots
- FX rates

Potential metrics:

- savings rate
- capital growth
- capital allocation
- income vs expenses
- expense categories
- transaction counts

Metric definitions belong in:

```text
docs/metrics.md
```

### Mental health

Current data includes deep-work minutes and categories such as:

```text
DE
English
```

### Physical health

Can be added when the data collection is sufficiently useful.

### Social health

Can be added when the data collection is sufficiently useful.

The four pillars do not need equal amounts of historical data.

---

## 10. Tableau

Tableau should consume the MART layer wherever practical:

```text
DWH
 ↓
MART
 ↓
Tableau
```

Tableau should primarily handle:

- visualisation
- filtering
- presentation
- limited presentation-specific calculations

Core business logic should remain in SQL/DWH/MART.

---

## 11. Python

Python is primarily responsible for ingestion and supporting pipeline logic.

Examples:

```text
CSV → RAW
API → RAW
```

It can also handle:

- API requests
- file discovery
- file hashing
- ingestion utilities
- selected validation utilities
- automated tests

SQL should handle most database transformations and analytical modelling.

---

## 12. SQL

SQL is primarily responsible for:

```text
RAW → STG
STG → DWH
DWH → MART
```

SQL files should be version-controlled:

```text
sql/
├── stg/
├── dwh/
└── mart/
```

During development they can be run manually from DBeaver.

Later Airflow executes them as part of the pipeline.

---

## 13. Airflow

Airflow is the orchestration layer.

It does not replace Python or SQL.

Its responsibility is to:

> Run pipeline tasks in the correct order and handle failures/retries.

Conceptual DAG:

```text
CSV / API
    ↓
ingestion
    ↓
RAW
    ↓
STG transformation
    ↓
validation
    ↓
DWH loading
    ↓
MART refresh
```

If validation fails, the relevant Airflow task fails and the result is recorded in `ctl`.

After correcting the source CSV, the pipeline can be rerun.

---

## 14. Docker

Docker provides a reproducible project environment.

Potential services:

```text
Docker Compose
├── PostgreSQL
├── Airflow
└── pipeline environment
```

The exact final configuration can remain as simple as practical.

---

## 15. Testing

There are two different testing concepts.

### Data-quality checks

Protect the data:

```text
Is amount numeric?
Does category exist?
Is interest positive?
Are required fields present?
```

### Automated tests

Protect the code:

```text
Does date construction work?
Does file hashing work?
Does ingestion behave correctly?
Does a transformation return the expected result?
```

Tests can live in:

```text
tests/
```

and use `pytest`.

---

## 16. GitHub Actions

GitHub Actions provides CI:

```text
git push
   ↓
GitHub Actions
   ↓
install dependencies
   ↓
run tests
   ↓
PASS / FAIL
```

Its purpose is to automatically verify that changes do not break important parts of the project.

---

## 17. Repository structure

Target structure:

```text
life_dashboard_v2/
│
├── docs/
│   ├── project_logic.md
│   ├── roadmap.md
│   ├── metrics.md
│   ├── data_dictionary.md
│   └── business_rules.md
│
├── src/
│   └── ingestion/
│       ├── transactions.py
│       ├── snapshots.py
│       └── fx_rates.py
│
├── sql/
│   ├── stg/
│   ├── dwh/
│   └── mart/
│
├── dags/
├── tests/
│
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
├── README.md
└── .gitignore
```

Real personal financial data should remain outside the public repository and be protected through `.gitignore`, environment variables and appropriate local configuration.

---

## 18. Complete system

```text
                         SOURCES
                    ┌──────┴──────┐
                    │             │
                   CSV           API
                    │             │
                    └──────┬──────┘
                           ↓
                         RAW
                           ↓
                 transform + validate
                           ↓
                         STG
                           ↓
                     facts + dims
                           ↓
                         DWH
                           ↓
                    domain datasets
                           ↓
                         MART
                           ↓
                       Tableau


                    ┌─────────────┐
                    │     CTL     │
                    │ file runs   │
                    │ errors      │
                    │ metadata    │
                    └─────────────┘

Python      → ingestion
SQL         → transformation/model
PostgreSQL  → storage
Airflow     → orchestration
Docker      → environment
pytest      → testing
GitHub      → version control
Actions     → CI
Tableau     → visualisation
```

---

## 19. Design principles

### Preserve source data

RAW represents what was received, not what we wish we had received.

### Don't silently fix personal data

If a value violates a business rule, report it rather than guessing.

### Keep layers separate

```text
RAW  → source representation
STG  → clean/validated data
DWH  → reusable analytical model
MART → domain/dashboard datasets
```

### Use simple tools appropriately

The dataset is personal-scale. PostgreSQL + Python + SQL is sufficient for the actual workload.

Airflow and Docker are included because they provide useful Data Engineering experience and reproducibility, not because the data requires them.

Apache Spark is not a core requirement.

### Make the pipeline reproducible

The same source data should produce predictable results.

### Make failures visible

Failed loads should be recorded in `ctl`, not silently ignored.

### Keep analytical logic close to the data

Core metric definitions and transformations should live in SQL/DWH/MART rather than being hidden inside Tableau.

### Build incrementally

The project should remain usable while new layers and technologies are added.

---

## Final concept

```text
I collect data
      ↓
The pipeline receives it
      ↓
RAW preserves the source
      ↓
STG checks and cleans it
      ↓
DWH models it
      ↓
MART turns it into useful information
      ↓
Tableau shows me what is happening in my life
```

Airflow coordinates the process, Docker makes the environment reproducible, tests protect the code, and GitHub Actions automatically checks changes.

The project is therefore not primarily a Tableau dashboard or a collection of SQL queries.

It is an **end-to-end personal Data Engineering system whose final output happens to be a life dashboard.**
