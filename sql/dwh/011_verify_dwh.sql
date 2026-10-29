-- DWH consistency checks. Every branch returns rows ONLY when something is wrong,
-- so an empty result = all checks passed.
-- NOTE: no blank lines inside this query on purpose. DBeaver treats a blank line as a statement
-- separator and would cut the UNION ALL in half.
-- 1. Row counts: STG vs DWH
SELECT 'transactions_count_mismatch' AS check_name,
       (SELECT COUNT(*) FROM stg.transactions) || ' in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_transactions) || ' in DWH' AS detail
WHERE (SELECT COUNT(*) FROM stg.transactions) <> (SELECT COUNT(*) FROM dwh.fact_transactions)
UNION ALL
SELECT 'snapshots_count_mismatch',
       (SELECT COUNT(*) FROM stg.snapshots) || ' in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_snapshots) || ' in DWH'
WHERE (SELECT COUNT(*) FROM stg.snapshots) <> (SELECT COUNT(*) FROM dwh.fact_snapshots)
UNION ALL
SELECT 'fx_rates_count_mismatch',
       (SELECT COUNT(*) FROM stg.fx_rates) || ' in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_fx_rates) || ' in DWH'
WHERE (SELECT COUNT(*) FROM stg.fx_rates) <> (SELECT COUNT(*) FROM dwh.fact_fx_rates)
-- 2. Every snapshot has an FX rate for its own currency on its date
UNION ALL
SELECT 'snapshot_missing_fx_rate',
       s.date_key || ' / currency_id ' || s.currency_id
FROM dwh.fact_snapshots s
LEFT JOIN dwh.fact_fx_rates fx
    ON fx.date_key = s.date_key AND fx.currency_id = s.currency_id
WHERE fx.fx_rate_id IS NULL
-- 3. Every snapshot date has a RUB rate (the mart converts everything to RUB)
UNION ALL
SELECT 'snapshot_date_missing_rub_rate', d.date_key::text
FROM (SELECT DISTINCT date_key FROM dwh.fact_snapshots) d
LEFT JOIN dwh.dim_currency rub ON rub.currency_code = 'RUB'
LEFT JOIN dwh.fact_fx_rates r
    ON r.date_key = d.date_key AND r.currency_id = rub.currency_id
WHERE r.fx_rate_id IS NULL
-- 4. Income must be positive (STG enforces it; re-checked at the model level)
UNION ALL
SELECT 'income_not_positive', f.date_key || ' / ' || c.category || ' / ' || f.amount
FROM dwh.fact_transactions f
JOIN dwh.dim_transaction_category c USING (category_id)
WHERE c.flow_type = 'Income' AND f.amount <= 0
-- 5. Deep work: row counts, total minutes and per-category minutes, STG vs DWH
UNION ALL
SELECT 'deep_work_count_mismatch',
       (SELECT COUNT(*) FROM stg.mental) || ' in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_deep_work) || ' in DWH'
WHERE (SELECT COUNT(*) FROM stg.mental) <> (SELECT COUNT(*) FROM dwh.fact_deep_work)
UNION ALL
SELECT 'deep_work_minutes_mismatch',
       (SELECT COALESCE(SUM(amount), 0) FROM stg.mental) || ' in STG vs '
    || (SELECT COALESCE(SUM(minutes), 0) FROM dwh.fact_deep_work) || ' in DWH'
WHERE (SELECT COALESCE(SUM(amount), 0) FROM stg.mental) <> (SELECT COALESCE(SUM(minutes), 0) FROM dwh.fact_deep_work)
UNION ALL
SELECT 'deep_work_category_minutes_mismatch', COALESCE(s.category, d.category)
FROM (SELECT clean_category AS category, SUM(amount) AS minutes FROM stg.mental GROUP BY 1) s
FULL JOIN (SELECT c.category, SUM(f.minutes) AS minutes
           FROM dwh.fact_deep_work f
           JOIN dwh.dim_mental_category c USING (mental_category_id) GROUP BY 1) d
    ON d.category = s.category
WHERE s.minutes IS DISTINCT FROM d.minutes
-- 6. Social: row counts and per-category counts, STG vs DWH
UNION ALL
SELECT 'social_count_mismatch',
       (SELECT COUNT(*) FROM stg.social) || ' in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_social_interactions) || ' in DWH'
WHERE (SELECT COUNT(*) FROM stg.social) <> (SELECT COUNT(*) FROM dwh.fact_social_interactions)
UNION ALL
SELECT 'social_category_count_mismatch', COALESCE(s.category, d.category)
FROM (SELECT clean_category AS category, COUNT(*) AS interactions FROM stg.social GROUP BY 1) s
FULL JOIN (SELECT c.category, COUNT(*) AS interactions
           FROM dwh.fact_social_interactions f
           JOIN dwh.dim_social_category c USING (social_category_id) GROUP BY 1) d
    ON d.category = s.category
WHERE s.interactions IS DISTINCT FROM d.interactions
-- 7. Physical: days and total steps, weigh-ins and total kg, gym sessions, STG vs DWH
UNION ALL
SELECT 'steps_days_mismatch',
       (SELECT COUNT(DISTINCT step_date) FROM stg.steps) || ' days in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_daily_steps) || ' in DWH'
WHERE (SELECT COUNT(DISTINCT step_date) FROM stg.steps) <> (SELECT COUNT(*) FROM dwh.fact_daily_steps)
UNION ALL
SELECT 'steps_total_mismatch',
       (SELECT COALESCE(SUM(steps), 0) FROM stg.steps) || ' in STG vs '
    || (SELECT COALESCE(SUM(steps), 0) FROM dwh.fact_daily_steps) || ' in DWH'
WHERE (SELECT COALESCE(SUM(steps), 0) FROM stg.steps) <> (SELECT COALESCE(SUM(steps), 0) FROM dwh.fact_daily_steps)
UNION ALL
SELECT 'weight_mismatch',
       (SELECT COUNT(*) || ' / ' || COALESCE(SUM(weight_kg), 0) FROM stg.body_weight) || ' in STG vs '
    || (SELECT COUNT(*) || ' / ' || COALESCE(SUM(weight_kg), 0) FROM dwh.fact_body_weight) || ' in DWH'
WHERE (SELECT COUNT(*) FROM stg.body_weight) <> (SELECT COUNT(*) FROM dwh.fact_body_weight)
   OR (SELECT COALESCE(SUM(weight_kg), 0) FROM stg.body_weight) <> (SELECT COALESCE(SUM(weight_kg), 0) FROM dwh.fact_body_weight)
UNION ALL
SELECT 'gym_count_mismatch',
       (SELECT COUNT(*) FROM stg.gym_sessions) || ' in STG vs '
    || (SELECT COUNT(*) FROM dwh.fact_gym_sessions) || ' in DWH'
WHERE (SELECT COUNT(*) FROM stg.gym_sessions) <> (SELECT COUNT(*) FROM dwh.fact_gym_sessions)
-- 8. Once an export is staged, every physical metric has its tracked period
UNION ALL
SELECT 'physical_metric_missing', m.metric
FROM (VALUES ('steps'), ('weight'), ('gym')) m (metric)
LEFT JOIN dwh.dim_physical_metric p ON p.metric = m.metric
WHERE p.metric IS NULL
  AND EXISTS (SELECT 1 FROM stg.health_export);
