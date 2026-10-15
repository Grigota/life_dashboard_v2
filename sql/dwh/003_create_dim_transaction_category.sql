CREATE TABLE IF NOT EXISTS dwh.dim_transaction_category (
    category_id  SERIAL PRIMARY KEY,
    category     TEXT NOT NULL UNIQUE,
    flow_type    TEXT NOT NULL CHECK (flow_type IN ('Income', 'Expense'))
);

-- Source: the STG lookup (all categories, not just the ones used so far).
INSERT INTO dwh.dim_transaction_category (category, flow_type)
SELECT DISTINCT clean_category, flow_type
FROM stg.transactions_category_lookup
ON CONFLICT (category) DO UPDATE
SET flow_type = EXCLUDED.flow_type;

-- Check: expect 10 rows (7 Expense, 3 Income)
-- SELECT * FROM dwh.dim_transaction_category ORDER BY category_id;