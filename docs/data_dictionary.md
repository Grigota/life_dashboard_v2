• Expenses are a net sum (SUM of signed amounts, then ABS).
• The savings rate uses a trailing 12-month window and RUB rows only.
• Conversion uses the monthly as-of rate (latest FX date on or before the month end).
• Every amount view has 3 rows per month, one per currency (RUB, USD, EUR).
• monthly_change on expenses is positive when you spent more.

## Mental pillar (deep work)

### raw.mental
Source rows exactly as received from `data/mental/mental_YYYY-MM.csv`.
One row = one study session as written in the source file.

| Column | Type | Description |
|---|---|---|
| `mental_id` | serial PK | Surrogate key |
| `day` | smallint | Day of month from the source row |
| `amount` | numeric | Session length in minutes |
| `category` | text | Category as written in the source (`DE`, `English`, `other`, …) |
| `source_file` | text | Source filename (gives year and month) |
| `loaded_at` | timestamp | When the row was loaded into RAW |
| `file_run_id` | int FK → `ctl.pipeline_runs` | Ingestion run that loaded the row |

### stg.mental_category_lookup
Valid deep work categories. Matching is case-insensitive and trimmed.

| Column | Type | Description |
|---|---|---|
| `raw_category` | text PK | Value to match in the source |
| `clean_category` | text | Standardised category: `DE`, `English`, `Other` |

### stg.mental
Validated sessions. One row = one study session.

| Column | Type | Description |
|---|---|---|
| `mental_id` | serial PK | Surrogate key |
| `raw_mental_id` | int FK → `raw.mental` | Source row (`ON DELETE CASCADE`) |
| `study_date` | date | Built from the filename month + `day` |
| `amount` | numeric | Session length in minutes (> 0) |
| `raw_category` | text | Category as written in the source |
| `clean_category` | text | Category from the lookup |
| `source_file` | text | Source filename |
| `file_run_id` | int FK → `ctl.pipeline_runs` | STG run that loaded the row |
| `loaded_at` | timestamp | When the row was loaded into STG |

### dwh.dim_mental_category

| Column | Type | Description |
|---|---|---|
| `mental_category_id` | serial PK | Surrogate key |
| `category` | text UK | `DE`, `English`, `Other` |

### dwh.fact_deep_work
One row = one study session. No unique constraint: several sessions can share a date
and category. Zero days are not stored.

| Column | Type | Description |
|---|---|---|
| `deep_work_id` | serial PK | Surrogate key |
| `date_key` | date FK → `dim_date` | Session date |
| `mental_category_id` | int FK → `dim_mental_category` | Category |
| `minutes` | numeric | Session length, `CHECK (minutes > 0)` |

### mart.mental_deep_work (view)
One row = one month. Every metric covers the trailing 12 months ending in that month.

| Column | Description |
|---|---|
| `month` | First day of the reported month |
| `window_days` | Tracked days in the window, zero days included |
| `deep_work_hours_per_week` | Window hours / (window_days / 7) |
| `deep_work_change` | Change vs previous month's trailing value |
| `active_days_per_week` | Window active days / (window_days / 7) |
| `active_days_change` | Change vs previous month's trailing value |
| `hours_per_active_day` | Window hours / window active days |
| `hours_per_active_day_change` | Change vs previous month's trailing value |

Notes:
- All categories (DE, English, Other) count as deep work.
- Zero days are derived from `dwh.dim_date` for every date in the tracked period
  (first day with data → last day with a row) that has no session.
- The window is shorter than 12 months until June 2027, because data starts on 2026-06-14.
  Averages always divide by the days actually in the window.
- The last month is partial until the next file arrives, so its trailing values can still change.

## Social pillar (interactions)
 
### raw.social
Source rows exactly as received from `data/social/social_YYYY-MM.csv`.
One row = one social interaction (in person or a phone call) as written in the source file.
 
| Column | Type | Description |
|---|---|---|
| `social_id` | serial PK | Surrogate key |
| `day` | smallint | Day of month from the source row |
| `category` | text | Category as written in the source (`Family`, `Friends`, `Other`, …) |
| `source_file` | text | Source filename (gives year and month) |
| `loaded_at` | timestamp | When the row was loaded into RAW |
| `file_run_id` | int FK → `ctl.pipeline_runs` | Ingestion run that loaded the row |
 
### stg.social_category_lookup
Valid social categories. Matching is case-insensitive and trimmed.
 
| Column | Type | Description |
|---|---|---|
| `raw_category` | text PK | Value to match in the source |
| `clean_category` | text | Standardised category: `Family`, `Friends`, `Other` |
 
### stg.social
Validated interactions. One row = one interaction.
 
| Column | Type | Description |
|---|---|---|
| `social_id` | serial PK | Surrogate key |
| `raw_social_id` | int FK → `raw.social` | Source row (`ON DELETE CASCADE`) |
| `interaction_date` | date | Built from the filename month + `day` |
| `raw_category` | text | Category as written in the source |
| `clean_category` | text | Category from the lookup |
| `source_file` | text | Source filename |
| `file_run_id` | int FK → `ctl.pipeline_runs` | STG run that loaded the row |
| `loaded_at` | timestamp | When the row was loaded into STG |
 
### dwh.dim_social_category
 
| Column | Type | Description |
|---|---|---|
| `social_category_id` | serial PK | Surrogate key |
| `category` | text UK | `Family`, `Friends`, `Other` |
 
### dwh.fact_social_interactions
Factless fact table: one row = one interaction, no measure column (the mart counts rows).
No unique constraint: several interactions can share a date and category.
Days without interactions are not stored.
 
| Column | Type | Description |
|---|---|---|
| `interaction_id` | serial PK | Surrogate key |
| `date_key` | date FK → `dim_date` | Interaction date |
| `social_category_id` | int FK → `dim_social_category` | Category |
 
### mart.social_interactions (view)
One row = one month x one category. Every metric covers the trailing 12 months ending in that month.
 
| Column | Description |
|---|---|
| `month` | First day of the reported month |
| `category` | `Family`, `Friends`, `Other` |
| `window_days` | Tracked days in the window |
| `window_interactions` | Interactions in the window |
| `interactions_per_month` | Window interactions / (window_days / 30.4375) |
| `interactions_change` | Change vs previous month's trailing value |
 
Notes:
- An interaction is any social contact, in person or by phone.
- The tracked period is whole months: first day of the first month with data → last day
  of the latest month with data. Months inside it without interactions count as zero.
- Every category appears in every month (0 when unused).
- Data starts in September 2026. The window is shorter than 12 months until August 2027.
  Averages always divide by the days actually in the window.
- The three categories share `window_days`, so they can be added to get a total.