• Expenses are a net sum (SUM of signed amounts, sign flipped so spending is positive; negative when repayments exceed spending).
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
| `raw_mental_id` | lineage to the RAW row, not enforced |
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
One row = one month. Every metric is that month's own value (no trailing window).
 
| Column | Description |
|---|---|
| `month` | First day of the reported month |
| `tracked_days` | Tracked days in the month, zero days included |
| `deep_work_hours_per_week` | Month hours / (tracked_days / 7) |
| `deep_work_change` | Change vs previous month's value |
| `active_days_per_week` | Month active days / (tracked_days / 7) |
| `active_days_change` | Change vs previous month's value |
| `hours_per_active_day` | Month hours / month active days |
| `hours_per_active_day_change` | Change vs previous month's value |
 
Notes:
- All categories (DE, English, Other) count as deep work.
- Zero days are derived from `dwh.dim_date` for every date in the tracked period
  (first day with data → last day of the latest month with data) that has no session.
- The first month (June 2026) is partial, because data starts on 2026-06-14.
  Averages always divide by the days actually tracked in the month.
- A monthly file is added only once its month is complete.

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
| `raw_social_id` | lineage to the RAW row, not enforced |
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
One row = one month x one category. The metric is that month's own count (no trailing window).
 
| Column | Description |
|---|---|
| `month` | First day of the reported month |
| `category` | `Family`, `Friends`, `Other` |
| `interactions` | Interactions in the month |
| `interactions_change` | Change vs previous month's count |
 
Notes:
- An interaction is any social contact, in person or by phone.
- The tracked period is whole months: first day of the first month with data → last day
  of the latest month with data. Months inside it without interactions count as zero.
- Every category appears in every month (0 when unused).
- Data starts in September 2026. A monthly file is added only once its month is complete,
  so every tracked month is a full month.
- The three categories can be added to get the month's total.

## Physical pillar (gym, steps, weight)
 
Source: the Apple Health export (`data/physical/apple_health_export/export.xml`).
The export holds the whole history every time, so every load is a full replace.
The weight scale (PICOOC) syncs to Health, so one export covers all three metrics.
 
### raw.health_export
One row = the loaded export.
 
| Column | Type | Description |
|---|---|---|
| `health_export_id` | serial PK | Surrogate key |
| `export_date` | text | Export timestamp as written (`2026-10-29 18:55:00 +0500`) |
| `source_file` | text | Source filename (`export.xml`) |
| `loaded_at` | timestamp | When the row was loaded into RAW |
| `file_run_id` | int FK → `ctl.pipeline_runs` | Ingestion run that loaded the row |
 
### raw.health_records
One row = one Health `<Record>` of a type we use (steps, body mass), from any source app.
 
| Column | Type | Description |
|---|---|---|
| `health_record_id` | serial PK | Surrogate key |
| `record_type` | text | `HKQuantityTypeIdentifierStepCount` or `HKQuantityTypeIdentifierBodyMass` |
| `source_name` | text | App or device that wrote the record |
| `unit` | text | Unit as written (`count`, `kg`) |
| `value` | numeric | Value as written |
| `start_date` / `end_date` / `creation_date` | text | Timestamps as written, offset included |
| `source_file`, `loaded_at`, `file_run_id` | | As in `raw.health_export` |
 
### raw.health_workouts
One row = one Health `<Workout>`, all activity types.
 
| Column | Type | Description |
|---|---|---|
| `health_workout_id` | serial PK | Surrogate key |
| `activity_type` | text | e.g. `HKWorkoutActivityTypeTraditionalStrengthTraining` |
| `source_name` | text | App that wrote the workout |
| `duration` / `duration_unit` | numeric / text | Duration as written (`min`) |
| `start_date` / `end_date` / `creation_date` | text | Timestamps as written |
| `source_file`, `loaded_at`, `file_run_id` | | As in `raw.health_export` |
 
### stg.health_source_lookup
Which Health sources count, per metric, and from which date. Every
(`source_type`, `source_name`) found in RAW must be listed, used or not.
 
| Column | Type | Description |
|---|---|---|
| `source_type` | text PK (with `source_name`) | Record type or workout activity type |
| `source_name` | text PK | App or device |
| `metric` | text | `steps`, `weight`, `gym` |
| `is_used` | boolean | Whether this source counts |
| `tracked_from` | date | First date that counts (NULL = from the first record) |
 
### stg.health_export
One row = the export date of the staged export (local date).
 
| Column | Type | Description |
|---|---|---|
| `health_export_id` | serial PK | Surrogate key |
| `raw_health_export_id` | lineage to the RAW row, not enforced |
| `export_date` | date | Local date of the export (this day is incomplete) |
| `file_run_id` | int FK → `ctl.pipeline_runs` | STG run that loaded the row |
| `loaded_at` | timestamp | When the row was loaded into STG |
 
### stg.steps
One row = one step record (a short time interval) from a used source.
 
| Column | Type | Description |
|---|---|---|
| `steps_id` | serial PK | Surrogate key |
| `raw_health_record_id` | lineage to the RAW row, not enforced |
| `step_date` | date | Local date the interval starts on |
| `steps` | numeric | Steps in the interval |
| `source_name` | text | Source app or device |
| `file_run_id`, `loaded_at` | | STG run and load time |
 
### stg.body_weight
One row = one weigh-in from a used source.
 
| Column | Type | Description |
|---|---|---|
| `weight_id` | serial PK | Surrogate key |
| `raw_health_record_id` | lineage to the RAW row, not enforced |
| `weigh_in_date` | date | Local date |
| `measured_at` | timestamp | Local time as written, offset dropped |
| `weight_kg` | numeric | Body weight |
| `source_name` | text | Source app |
| `file_run_id`, `loaded_at` | | STG run and load time |
 
### stg.gym_sessions
One row = one gym session (strength training workout) from `tracked_from` on.
 
| Column | Type | Description |
|---|---|---|
| `gym_session_id` | serial PK | Surrogate key |
| `raw_health_workout_id` | lineage to the RAW row, not enforced |
| `session_date` | date | Local date the session starts on |
| `duration_minutes` | numeric | Session length |
| `source_name` | text | Source app |
| `file_run_id`, `loaded_at` | | STG run and load time |
 
### dwh.dim_physical_metric
One row = one physical metric with its tracked period.
 
| Column | Type | Description |
|---|---|---|
| `physical_metric_id` | serial PK | Surrogate key |
| `metric` | text UK | `steps`, `weight`, `gym` |
| `tracked_from` | date | Lookup's `tracked_from`, otherwise the first record |
| `tracked_to` | date | Day before the export |
 
### dwh.fact_daily_steps
One row = one day's total steps. Days without any step record are not stored.
 
| Column | Type | Description |
|---|---|---|
| `daily_steps_id` | serial PK | Surrogate key |
| `date_key` | date FK → `dim_date`, UK | Day (enforces the grain) |
| `steps` | numeric | Total steps, `CHECK (steps >= 0)` |
 
### dwh.fact_body_weight
One row = one weigh-in. Several weigh-ins can share a date.
 
| Column | Type | Description |
|---|---|---|
| `weigh_in_id` | serial PK | Surrogate key |
| `date_key` | date FK → `dim_date` | Day |
| `measured_at` | timestamp | Local time |
| `weight_kg` | numeric | `CHECK (weight_kg > 0)` |
 
### dwh.fact_gym_sessions
One row = one gym session. No unique constraint. Days without a session are not stored.
 
| Column | Type | Description |
|---|---|---|
| `gym_session_id` | serial PK | Surrogate key |
| `date_key` | date FK → `dim_date` | Session date |
| `duration_minutes` | numeric | `CHECK (duration_minutes > 0)` |
 
### mart.physical_health (view)
One row = one month. Every metric is that month's own value (no trailing window).
Each metric is filled only inside its own tracked period.
 
| Column | Description |
|---|---|
| `month` | First day of the reported month |
| `steps_days` | Days with step records in the month |
| `steps_per_day` | Month steps / days with records |
| `steps_per_day_change` | Change vs previous month's value |
| `gym_tracked_days` | Tracked days in the month (zero days included) |
| `gym_sessions` | Sessions in the month |
| `gym_sessions_per_month` | Month sessions / (gym_tracked_days / 30.4375) |
| `gym_sessions_change` | Change vs previous month's value |
| `weigh_in_days` | Days with a weigh-in this month |
| `weight_kg` | Average of this month's daily averages |
| `weight_change` | This month's weight minus last month's (NULL if either is missing) |
 
Notes:
- Steps and gym are monthly averages over the days tracked. The latest month is partial
  until the next export, so none of them is understated.
- Gym is divided by the days tracked, not by calendar days, so a partial month and 28- vs
  31-day months stay comparable.
- Weight is a state: the latest month is the current value.

## Public views (public dashboard)

Tableau Public uploads the workbook's data, and anyone may download it. These two views are
the only data the public workbook uses. They hold rates, counts and percentages only,
never money amounts. `tests/mart/mart_test_public.py` fails if a column is added without
review. `scripts/export_tableau.py` exports them to `tableau_exports/public/`.

### mart.public_kpis (view)
One row = one month. Every column comes unchanged from its pillar's mart view; a metric is
NULL in months its pillar was not tracked. Finance savings rate is trailing 12 months;
social, physical and mental metrics are the month's own value.
 
| Column | Source | Description |
|---|---|---|
| `month` | | First day of the reported month |
| `savings_rate`, `savings_rate_change` | `finance_savings_rate` | Savings rate, trailing 12 months (%), and its shift |
| `capital_growth_pct` | `finance_capital_growth` (USD rows) | Capital growth as % of the previous month's capital |
| `family_per_month`, `friends_per_month`, `other_per_month` | `social_interactions` (`interactions`) | Interactions in the month |
| `family_change`, `friends_change`, `other_change` | `social_interactions` | Change vs previous month's count |
| `gym_sessions_per_month`, `gym_sessions_change` | `physical_health` | Gym sessions / month, and change vs previous month |
| `steps_per_day`, `steps_per_day_change` | `physical_health` | Steps / day in the month, and change vs previous month |
| `weight_kg`, `weight_change` | `physical_health` | Average of the month's daily averages, and change vs last month |
| `deep_work_hours_per_week`, `deep_work_change` | `mental_deep_work` | Deep work h/week in the month, and change vs previous month |
| `active_days_per_week`, `active_days_change` | `mental_deep_work` | Active days / week in the month, and change vs previous month |
| `hours_per_active_day`, `hours_per_active_day_change` | `mental_deep_work` | Hours per active day in the month, and change vs previous month |
 
Column names are unchanged from the trailing-12-month version, so the Tableau workbook and
`tests/mart/mart_test_public.py` keep working.

### mart.public_capital_allocation (view)
One row = one month x one capital group. Shares only, no amounts. Shares are the same in
every display currency, so the RUB rows are used.

| Column | Description |
|---|---|
| `month` | First day of the reported month |
| `capital_group` | `Deposits`, `Savings`, `Currency`, `Emergency`, `Broker` |
| `share_pct` | Group's share of total capital (%) |
| `share_change` | Change vs previous month (percentage points) |

### mart.finance_capital_growth: new column
`capital_growth_pct` = capital growth as % of last month's capital, in the row's currency.
Used by `public_kpis` (USD rows).