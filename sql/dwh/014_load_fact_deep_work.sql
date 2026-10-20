-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_deep_work;

INSERT INTO dwh.fact_deep_work (date_key, mental_category_id, minutes)
SELECT
    sm.study_date,
    dc.mental_category_id,
    sm.amount
FROM stg.mental sm
LEFT JOIN dwh.dim_mental_category dc
    ON dc.category = sm.clean_category;
-- LEFT JOIN on purpose: an unmatched category gives mental_category_id = NULL,
-- which violates NOT NULL and fails loudly instead of dropping the row.

-- Consistency checks (both should show identical numbers):
-- SELECT COUNT(*), SUM(amount) FROM stg.mental;
-- SELECT COUNT(*), SUM(minutes) FROM dwh.fact_deep_work;
