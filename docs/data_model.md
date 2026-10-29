# DWH data model

The `dwh` schema holds the reusable analytical model: seven dimensions and eight fact tables. Dashboard-specific logic (savings rate, capital growth, RUB conversion, deep work
averages and zero days) lives in `mart`, not here.

## ER diagram

```mermaid
erDiagram
    dim_date ||--o{ fact_transactions : "date_key"
    dim_date ||--o{ fact_snapshots : "date_key"
    dim_date ||--o{ fact_fx_rates : "date_key"
    dim_transaction_category ||--o{ fact_transactions : "category_id"
    dim_capital_category ||--o{ fact_snapshots : "capital_category_id"
    dim_currency ||--o{ fact_snapshots : "currency_id"
    dim_currency ||--o{ fact_fx_rates : "currency_id"
    dim_date ||--o{ fact_deep_work : "date_key"
    dim_mental_category ||--o{ fact_deep_work : "mental_category_id"
    dim_date ||--o{ fact_social_interactions : "date_key"
    dim_social_category ||--o{ fact_social_interactions : "social_category_id"
    dim_date ||--o{ fact_daily_steps : "date_key"
    dim_date ||--o{ fact_body_weight : "date_key"
    dim_date ||--o{ fact_gym_sessions : "date_key"

    dim_date {
        date date_key PK
        smallint year
        smallint quarter
        smallint month
        date month_start
        smallint day_of_month
        smallint day_of_week
        smallint iso_week
    }
    dim_currency {
        int currency_id PK
        text currency_code UK
    }
    dim_transaction_category {
        int category_id PK
        text category UK
        text flow_type
    }
    dim_capital_category {
        int capital_category_id PK
        text account UK
        text capital_group
    }
    dim_mental_category {
        int mental_category_id PK
        text category UK
    }
    dim_social_category {
        int social_category_id PK
        text category UK
    }
    dim_physical_metric {
        int physical_metric_id PK
        text metric UK
        date tracked_from
        date tracked_to
    }
    fact_transactions {
        int transaction_id PK
        date date_key FK
        int category_id FK
        numeric amount
    }
    fact_snapshots {
        int snapshot_id PK
        date date_key FK
        int capital_category_id FK
        int currency_id FK
        numeric amount
    }
    fact_fx_rates {
        int fx_rate_id PK
        date date_key FK
        int currency_id FK
        numeric rate_to_usd
    }
    fact_deep_work {
        int deep_work_id PK
        date date_key FK
        int mental_category_id FK
        numeric minutes
    }
    fact_social_interactions {
        int interaction_id PK
        date date_key FK
        int social_category_id FK
    }
    fact_daily_steps {
        int daily_steps_id PK
        date date_key FK
        numeric steps
    }
    fact_body_weight {
        int weigh_in_id PK
        date date_key FK
        timestamp measured_at
        numeric weight_kg
    }
    fact_gym_sessions {
        int gym_session_id PK
        date date_key FK
        numeric duration_minutes
    }
```

## Grain

| Table | One row = |
|---|---|
| `fact_transactions` | one financial transaction |
| `fact_snapshots` | one account balance, in one currency, on one snapshot date |
| `fact_fx_rates` | one FX-rate observation for one currency on one date |
| `fact_deep_work` | one study session (one source row) |
| `fact_social_interactions` | one social interaction (one source row) |
| `fact_daily_steps` | one day's total steps |
| `fact_body_weight` | one weigh-in |
| `fact_gym_sessions` | one gym session |

## Keys and constraints

| Table | Primary key | Foreign keys | Other constraints |
|---|---|---|---|
| `dim_date` | `date_key` (the date itself) | none | generated 2020-01-01 to 2030-12-31 |
| `dim_currency` | `currency_id` | none | `UNIQUE (currency_code)` |
| `dim_transaction_category` | `category_id` | none | `UNIQUE (category)`, `flow_type IN ('Income', 'Expense')` |
| `dim_capital_category` | `capital_category_id` | none | `UNIQUE (account)` |
| `dim_mental_category` | `mental_category_id` | none | `UNIQUE (category)` |
| `dim_social_category` | `social_category_id` | none | `UNIQUE (category)` |
| `dim_physical_metric` | `physical_metric_id` | none | `UNIQUE (metric)`, `tracked_to >= tracked_from` |
| `fact_transactions` | `transaction_id` | `date_key` → `dim_date`, `category_id` → `dim_transaction_category` | none (identical transactions are legitimate) |
| `fact_snapshots` | `snapshot_id` | `date_key` → `dim_date`, `capital_category_id` → `dim_capital_category`, `currency_id` → `dim_currency` | `UNIQUE (date_key, capital_category_id, currency_id)`, `amount >= 0` |
| `fact_fx_rates` | `fx_rate_id` | `date_key` → `dim_date`, `currency_id` → `dim_currency` | `UNIQUE (date_key, currency_id)`, `rate_to_usd > 0` |
| `fact_deep_work` | `deep_work_id` | `date_key` → `dim_date`, `mental_category_id` → `dim_mental_category` | `minutes > 0`; no unique constraint (several sessions can share a date and category) |
| `fact_social_interactions` | `interaction_id` | `date_key` → `dim_date`, `social_category_id` → `dim_social_category` | none (several interactions can share a date and category) |
| `fact_daily_steps` | `daily_steps_id` | `date_key` → `dim_date` | `UNIQUE (date_key)`, `steps >= 0` |
| `fact_body_weight` | `weigh_in_id` | `date_key` → `dim_date` | `weight_kg > 0` |
| `fact_gym_sessions` | `gym_session_id` | `date_key` → `dim_date` | `duration_minutes > 0`; no unique constraint |

## Design notes

- **Surrogate keys** on every table except `dim_date`, which uses the date as its key.
- **Loading:** dimensions are upserted on their natural key, so IDs stay stable. Facts are
  full-refreshed from `stg` (`TRUNCATE` + `INSERT`) inside one transaction. There are no
  foreign keys from `dwh` to `stg` row IDs.
- **Failures are loud:** fact loads use `LEFT JOIN` to the dimensions, so an unmatched value
  produces a `NULL` key and violates `NOT NULL` instead of dropping the row silently.
- **Amounts:** `fact_transactions.amount` is signed, and `flow_type` comes from the category
  dimension. `fact_snapshots.amount` stays in the original currency.
- **RUB conversion happens in `mart`:** `rate_to_usd` means units of currency per 1 USD, so
  an amount in currency X becomes RUB as `amount / rate_X * rate_RUB` using rates for the
  same date.
- **Positive expense amounts are valid** (e.g. lent money that is repaid). Expense totals
  are net sums, so they reduce the category's expense.
- **Zero days are not stored:** `fact_deep_work` holds only real sessions. The mart
  derives zero days from `dim_date` for every date in the tracked period with no session.
- **Verification:** `sql/dwh/011_verify_dwh.sql` returns rows only when something is wrong.
- **Factless fact:** `fact_social_interactions` has no measure column. One row is one
  interaction, and the mart counts rows. Days without interactions are not stored; the
  mart derives them from `dim_date`, using whole months as the tracked period.
- **Daily steps grain:** Health stores steps in short intervals that mean nothing on
  their own, so the warehouse keeps one row per day (the daily total).
- **Tracked periods as a dimension:** `dim_physical_metric` holds each metric's first and
  last tracked day. The marts need both ends: gym counts from 2026-03-01 even before the
  first session, and every metric ends the day before the export. The facts don't
  reference it with a foreign key, because each fact already belongs to one metric.