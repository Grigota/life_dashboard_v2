-- Full refresh from STG. Run both statements in one transaction.
TRUNCATE dwh.fact_social_interactions;

INSERT INTO dwh.fact_social_interactions (date_key, social_category_id)
SELECT
    ss.interaction_date,
    dc.social_category_id
FROM stg.social ss
LEFT JOIN dwh.dim_social_category dc
    ON dc.category = ss.clean_category;
-- LEFT JOIN on purpose: an unmatched category gives social_category_id = NULL,
-- which violates NOT NULL and fails loudly instead of dropping the row.

-- Consistency check (both should show identical numbers):
-- SELECT COUNT(*) FROM stg.social;
-- SELECT COUNT(*) FROM dwh.fact_social_interactions;
