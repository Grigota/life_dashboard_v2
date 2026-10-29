-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_gym_sessions;

INSERT INTO dwh.fact_gym_sessions (date_key, duration_minutes)
SELECT session_date, duration_minutes
FROM stg.gym_sessions;

-- Consistency check (both should show identical numbers):
-- SELECT COUNT(*), SUM(duration_minutes) FROM stg.gym_sessions;
-- SELECT COUNT(*), SUM(duration_minutes) FROM dwh.fact_gym_sessions;
