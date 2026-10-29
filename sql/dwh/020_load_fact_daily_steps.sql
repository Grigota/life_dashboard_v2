-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_daily_steps;

INSERT INTO dwh.fact_daily_steps (date_key, steps)
SELECT step_date, SUM(steps)
FROM stg.steps
GROUP BY step_date;
-- A date outside dwh.dim_date violates the foreign key and fails loudly.

-- Consistency checks (both should show identical numbers):
-- SELECT COUNT(DISTINCT step_date), SUM(steps) FROM stg.steps;
-- SELECT COUNT(*), SUM(steps) FROM dwh.fact_daily_steps;
