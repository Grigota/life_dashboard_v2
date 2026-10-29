-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_body_weight;

INSERT INTO dwh.fact_body_weight (date_key, measured_at, weight_kg)
SELECT weigh_in_date, measured_at, weight_kg
FROM stg.body_weight;

-- Consistency checks (both should show identical numbers):
-- SELECT COUNT(*), SUM(weight_kg) FROM stg.body_weight;
-- SELECT COUNT(*), SUM(weight_kg) FROM dwh.fact_body_weight;
